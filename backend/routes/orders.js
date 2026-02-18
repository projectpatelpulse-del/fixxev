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

        if (savedOrder.status === 'Completed') {
            const updatePromises = items.map(async (item) => {
                if (item.productId) {
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: -item.quantity } }
                    );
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

        // SCENARIO 1: Status changed TO 'Completed' -> DEDUCT Stock
        if (oldStatus !== 'Completed' && status === 'Completed') {
            const deductPromises = order.items.map(async (item) => {
                if (item.productId) {
                    await NewProduct.findByIdAndUpdate(
                        item.productId,
                        { $inc: { stock: -item.quantity } }
                    );
                }
            });
            await Promise.all(deductPromises);
        }
        // SCENARIO 2: Status changed FROM 'Completed' TO something else -> RESTORE Stock
        else if (oldStatus === 'Completed' && status !== 'Completed') {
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
