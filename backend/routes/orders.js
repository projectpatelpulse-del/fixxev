const express = require('express');
const router = express.Router();
const Order = require('../models/Order');
const NewProduct = require('../models/NewProduct');

// Get all orders
router.get('/', async (req, res) => {
    try {
        const orders = await Order.find().sort({ createdAt: -1 });
        res.json(orders);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create new order (Centralized Inventory Logic)
router.post('/', async (req, res) => {
    const { orderId, customerName, source, items, totalAmount, paymentStatus } = req.body;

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
            items,
            totalAmount,
            paymentStatus
        });

        const savedOrder = await newOrder.save();

        // 2. Update Inventory (Deduct Stock)
        // We use Promise.all for parallel updates
        const updatePromises = items.map(async (item) => {
            if (item.productId) {
                // Determine source multiplier? 
                // Stock always decreases on sale.
                // If return/cancel, we might increase.

                await NewProduct.findByIdAndUpdate(
                    item.productId,
                    { $inc: { stock: -item.quantity } }
                );
            }
        });

        await Promise.all(updatePromises);

        res.status(201).json(savedOrder);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update Order Status (e.g. Cancelled -> Restock?)
router.put('/:id/status', async (req, res) => {
    const { status } = req.body;
    try {
        const order = await Order.findById(req.params.id);
        if (!order) return res.status(404).json({ message: 'Order not found' });

        const oldStatus = order.status;
        order.status = status;
        await order.save();

        // If cancelling, restore stock
        if (status === 'Cancelled' && oldStatus !== 'Cancelled') {
            const restorePromises = order.items.map(async (item) => {
                if (item.productId) {
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: item.quantity } }
                    );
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
