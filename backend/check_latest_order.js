const mongoose = require('mongoose');
const Order = require('./models/Order');
const User = require('./models/User');
require('dotenv').config();

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const order = await Order.findOne().sort({ createdAt: -1 });
    console.log('Latest Order:', JSON.stringify(order, null, 2));

    if (order.userId) {
        const user = await User.findById(order.userId);
        console.log('Linked User:', JSON.stringify(user, null, 2));
    }

    await mongoose.disconnect();
}

check();
