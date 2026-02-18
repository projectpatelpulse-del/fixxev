const express = require('express');
const router = express.Router();
const Order = require('../models/Order');

router.get('/', async (req, res) => {
    try {
        const orders = await Order.find({ status: { $in: ['Shipped', 'Delivered'] } }).sort({ createdAt: -1 });
        const invoices = orders.map(o => ({
            id: o._id,
            invoiceNumber: `INV-${o._id.toString().substring(18).toUpperCase()}`,
            orderId: o._id,
            amount: o.totalAmount,
            date: o.createdAt,
            customer: o.customerName,
            status: 'Paid'
        }));
        res.json(invoices);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});
module.exports = router;
