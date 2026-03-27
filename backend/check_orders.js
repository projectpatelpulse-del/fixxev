const mongoose = require('mongoose');
require('dotenv').config();
const Order = require('./models/Order');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const orders = await Order.find({});
    console.log('Total Orders:', orders.length);
    orders.forEach(o => {
        console.log(`- ID: ${o.orderId}, Client: ${o.customerName}, Status: ${o.status}, PaymentStatus: ${o.paymentStatus}`);
    });
    process.exit(0);
}

check();
