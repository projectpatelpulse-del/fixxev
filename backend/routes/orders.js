const express = require('express');
const router = express.Router();
const Order = require('../models/Order');
const NewProduct = require('../models/NewProduct');
const Franchise = require('../models/Franchise');
const Warehouse = require('../models/Warehouse');
const auth = require('../middleware/auth');

// Update inventory logic
const updateInventory = async (order, isCompleted) => {
    const Inventory = require('../models/Inventory');
    const StockMovement = require('../models/StockMovement');

    const promises = order.items.map(async (item) => {
        if (!item.productId) return;

        const quantityChange = isCompleted ? item.quantity : -item.quantity;

        // 1. Global Stock Management (NewProduct)
        await NewProduct.findByIdAndUpdate(
            item.productId,
            { $inc: { stock: -quantityChange } }
        );

        // 2. Local Stock Management (Franchise or Warehouse)
        if (order.type === 'Purchase') {
            // A. Franchise Inventory
            if (order.franchiseId) {
                const result = await Franchise.updateOne(
                    { _id: order.franchiseId, "inventory.product": item.productId },
                    {
                        $inc: { "inventory.$.stock": quantityChange },
                        $set: { "inventory.$.lastUpdated": new Date() }
                    }
                );
                if (result.matchedCount === 0 && isCompleted) {
                    await Franchise.findByIdAndUpdate(order.franchiseId, {
                        $push: { inventory: { product: item.productId, stock: item.quantity, lastUpdated: new Date() } }
                    });
                }
            }
            // B. Warehouse Inventory
            else if ((order.source === 'Warehouse' || order.source === 'Warehouse Request') && (order.warehouseId || order.franchiseId)) {
                const targetId = order.warehouseId || order.franchiseId;

                let inventory = await Inventory.findOne({
                    productId: item.productId,
                    warehouseId: targetId
                });

                if (!inventory) {
                    inventory = new Inventory({
                        productId: item.productId,
                        warehouseId: targetId,
                        quantity: 0
                    });
                }

                inventory.quantity += quantityChange;
                await inventory.save();

                // Log Movement
                const movement = new StockMovement({
                    productId: item.productId,
                    toWarehouseId: targetId,
                    type: 'Order Fulfillment',
                    quantity: quantityChange,
                    notes: `Inventory update for Order #${order.orderId}`,
                    performedBy: null // System
                });
                await movement.save();
            }
        }
    });
    await Promise.all(promises);
};

// Get all orders
router.get('/', auth, async (req, res) => {
    try {
        const page = parseInt(req.query.page) || 1;
        const limit = parseInt(req.query.limit) || 20;
        const skip = (page - 1) * limit;

        let query = {};
        if (req.admin.role === 'franchise_admin') {
            query = { franchiseId: req.admin.storeId };
        } else if (req.admin.role === 'warehouse_admin') {
            query = { warehouseId: req.admin.warehouseId };
        }

        const orders = await Order.find(query)
            .populate('franchiseId', 'name ownerName email mobile address city pincode gstNumber')
            .populate('warehouseId', 'name adminEmail phone contactPerson gstNumber location')
            .populate('userId', 'name email phone gstin designation billingAddress city state zipCode')
            .sort({ createdAt: -1 })
            .skip(skip)
            .limit(limit);

        const total = await Order.countDocuments(query);
        const confirmedCount = await Order.countDocuments({ ...query, status: 'Confirmed' });
        const processingCount = await Order.countDocuments({ ...query, status: { $in: ['Processing', 'Pending'] } });
        const shippedCount = await Order.countDocuments({ ...query, status: 'Shipped' });
        const completedCount = await Order.countDocuments({ ...query, status: 'Completed' });
        const cancelledCount = await Order.countDocuments({ ...query, status: 'Cancelled' });

        res.json({
            orders,
            total,
            confirmedCount,
            processingCount,
            shippedCount,
            completedCount,
            cancelledCount,
            page,
            limit,
            totalPages: Math.ceil(total / limit)
        });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Get orders for a specific franchise
router.get('/franchise/:franchiseId', auth, async (req, res) => {
    try {
        if (req.admin.role === 'franchise_admin' && req.admin.storeId !== req.params.franchiseId) {
            return res.status(403).json({ message: 'Unauthorized: Access restricted to assigned franchise' });
        }
        const orders = await Order.find({ franchiseId: req.params.franchiseId })
            .populate('franchiseId', 'name ownerName email mobile address city pincode gstNumber')
            .populate('warehouseId', 'name adminEmail phone contactPerson gstNumber location')
            .sort({ createdAt: -1 });
        res.json(orders);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create new order (Centralized Inventory Logic)
router.post('/', async (req, res) => {
    console.log('Order Creation Request Body:', JSON.stringify(req.body, null, 2));
    const { orderId, customerName, customerPhone, customerEmail, designation, source, franchiseId, userId, type, items, totalAmount, paymentStatus, gstNumber, billingAddress, billingCity, billingZip, shippingAddress, shippingCity, shippingZip, state } = req.body;
    let { warehouseId } = req.body;

    if (!warehouseId && req.role === 'warehouse_admin') {
        warehouseId = req.warehouseId;
    }

    // Validate request
    if (!items || items.length === 0) {
        return res.status(400).json({ message: 'Order must contain items' });
    }

    try {
        // 1. Create Order
        const newOrder = new Order({
            orderId: orderId || `ORD-${Date.now()}`,
            customerName,
            customerPhone,
            customerEmail,
            designation,
            source,
            franchiseId,
            warehouseId,
            userId,
            type: type || 'Customer',
            items,
            totalAmount,
            paymentStatus,
            gstNumber,
            billingAddress,
            billingCity,
            billingZip,
            shippingAddress,
            shippingCity,
            shippingZip,
            state
        });

        const savedOrder = await newOrder.save();



        if (savedOrder.status === 'Completed') {
            await updateInventory(savedOrder, true);
        }

        // Emit Socket Event
        const io = req.app.get('io');
        if (io) {
            io.emit('new_order', savedOrder);
        }


        res.status(201).json(savedOrder);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update Order Status
router.put('/:id/status', async (req, res) => {
    const { status } = req.body;
    try {
        const order = await Order.findById(req.params.id);
        if (!order) return res.status(404).json({ message: 'Order not found' });

        const oldStatus = order.status;

        if (oldStatus === 'Completed' && status !== 'Completed') {
            return res.status(400).json({ message: 'Cannot change status of a completed order' });
        }

        if (oldStatus === 'Cancelled' && status !== 'Cancelled') {
            return res.status(400).json({ message: 'Cannot change status of a cancelled order' });
        }

        // Use updateOne instead of save() to avoid triggering full validation on other fields 
        // like 'source', which can fail if the data was created with a value no longer matching
        // the current enum or if the server is running with an outdated model definition.
        await Order.updateOne({ _id: req.params.id }, { status: status });
        order.status = status; // Update local object for the inventory logic below

        // SCENARIO 1: Status changed TO 'Completed' -> Update Inventories
        if (oldStatus !== 'Completed' && status === 'Completed') {
            await updateInventory(order, true);
        }
        // SCENARIO 2: Status changed FROM 'Completed' TO something else -> REVERSE Inventories
        else if (oldStatus === 'Completed' && status !== 'Completed') {
            await updateInventory(order, false);
        }


        res.json(order);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Save Invoice Details
router.put('/:id/invoice-details', async (req, res) => {
    try {
        const order = await Order.findById(req.params.id);
        if (!order) return res.status(404).json({ message: 'Order not found' });

        const { invoiceType, details } = req.body;
        // Use updateOne instead of save() to avoid triggering validation on all fields
        // which might contain enum values no longer in our strict schema (e.g. 'Confirmed' or 'Warehouse')
        if (!order.invoiceDetails) {
            order.invoiceDetails = new Map();
        }
        order.invoiceDetails.set(invoiceType, details);

        await Order.updateOne(
            { _id: req.params.id },
            { $set: { [`invoiceDetails.${invoiceType}`]: details } }
        );

        res.json({ message: 'Invoice details updated successfully', invoiceType });
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete Order
router.delete('/:id', auth, async (req, res) => {
    try {
        const order = await Order.findById(req.params.id);
        if (!order) return res.status(404).json({ message: 'Order not found' });

        // If order was completed, reverse inventory before deleting
        if (order.status === 'Completed') {
            await updateInventory(order, false);
        }

        await Order.findByIdAndDelete(req.params.id);
        res.json({ message: 'Order deleted successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
