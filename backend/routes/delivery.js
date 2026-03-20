const express = require('express');
const router = express.Router();
const Order = require('../models/Order');

router.get('/', async (req, res) => {
    try {
        const orders = await Order.find({ status: { $in: ['Processing', 'Shipped', 'Delivered'] } }).sort({ createdAt: -1 });
        const deliveries = orders.map(o => ({
            id: o._id,
            trackingId: `TRK-${o._id.toString().substring(18).toUpperCase()}`,
            orderId: o._id,
            customerName: o.customerName,
            address: o.shippingAddress || 'N/A',
            status: o.status,
            expectedDate: new Date(o.createdAt.getTime() + 5*24*60*60*1000)
        }));
        res.json(deliveries);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});
module.exports = router;
