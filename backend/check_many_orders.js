const mongoose = require('mongoose');
const Order = require('./models/Order');
const User = require('./models/User');
require('dotenv').config();

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const orders = await Order.find().sort({ createdAt: -1 }).limit(5);
    console.log('Last 5 Orders:', JSON.stringify(orders.map(o => ({
        id: o.orderId,
        createdAt: o.createdAt,
        userId: o.userId,
        customerName: o.customerName,
        customerPhone: o.customerPhone
    })), null, 2));
    await mongoose.disconnect();
}

check();
