const express = require('express');
const router = express.Router();
const Order = require('../models/Order');
const NewProduct = require('../models/NewProduct');
const Franchise = require('../models/Franchise');

// Get all orders
router.get('/', async (req, res) => {
    try {
        const orders = await Order.find().sort({ createdAt: -1 });
        res.json(orders);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Get orders for a specific franchise
router.get('/franchise/:franchiseId', async (req, res) => {
    try {
        const orders = await Order.find({ franchiseId: req.params.franchiseId }).sort({ createdAt: -1 });
        res.json(orders);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create new order (Centralized Inventory Logic)
router.post('/', async (req, res) => {
    const { orderId, customerName, source, franchiseId, type, items, totalAmount, paymentStatus } = req.body;

    // Validate request
    if (!items || items.length === 0) {
        return res.status(400).json({ message: 'Order must contain items' });
    }

    try {
        // 1. Create Order
        const newOrder = new Order({
            orderId: orderId || `ORD-${Date.now()}`,
            customerName,
            source,
            franchiseId,
            type: type || 'Customer',
            items,
            totalAmount,
            paymentStatus
        });

        const savedOrder = await newOrder.save();

        if (savedOrder.status === 'Completed') {
            const updatePromises = items.map(async (item) => {
                if (item.productId) {
                    // Central Inventory Deduction
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: -item.quantity } }
                    );

                    // Franchise Inventory Addition (if Purchase)
                    if (savedOrder.type === 'Purchase' && savedOrder.franchiseId) {
                        await Franchise.updateOne(
                            { _id: savedOrder.franchiseId, "inventory.product": item.productId },
                            {
                                $inc: { "inventory.$.stock": item.quantity },
                                $set: { "inventory.$.lastUpdated": new Date() }
                            }
                        );

                        // If not exists, push new item
                        const fr = await Franchise.findOne({ _id: savedOrder.franchiseId, "inventory.product": item.productId });
                        if (!fr) {
                            await Franchise.findByIdAndUpdate(savedOrder.franchiseId, {
                                $push: { inventory: { product: item.productId, stock: item.quantity, lastUpdated: new Date() } }
                            });
                        }
                    }
                }
            });
            await Promise.all(updatePromises);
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
        order.status = status;
        await order.save();

        // SCENARIO 1: Status changed TO 'Completed' -> DEDUCT Stock from CRM, ADD to Franchise
        if (oldStatus !== 'Completed' && status === 'Completed') {
            const deductPromises = order.items.map(async (item) => {
                if (item.productId) {
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: -item.quantity } }
                    );

                    if (order.type === 'Purchase' && order.franchiseId) {
                        const result = await Franchise.updateOne(
                            { _id: order.franchiseId, "inventory.product": item.productId },
                            {
                                $inc: { "inventory.$.stock": item.quantity },
                                $set: { "inventory.$.lastUpdated": new Date() }
                            }
                        );

                        if (result.matchedCount === 0) {
                            await Franchise.findByIdAndUpdate(order.franchiseId, {
                                $push: { inventory: { product: item.productId, stock: item.quantity, lastUpdated: new Date() } }
                            });
                        }
                    }
                }
            });
            await Promise.all(deductPromises);
        }
        // SCENARIO 2: Status changed FROM 'Completed' TO something else -> RESTORE Stock to CRM, REMOVE from Franchise
        else if (oldStatus === 'Completed' && status !== 'Completed') {
            const restorePromises = order.items.map(async (item) => {
                if (item.productId) {
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: item.quantity } }
                    );

                    if (order.type === 'Purchase' && order.franchiseId) {
                        await Franchise.updateOne(
                            { _id: order.franchiseId, "inventory.product": item.productId },
                            {
                                $inc: { "inventory.$.stock": -item.quantity },
                                $set: { "inventory.$.lastUpdated": new Date() }
                            }
                        );
                    }
                }
            });
            await Promise.all(restorePromises);
        }


        res.json(order);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

module.exports = router;
