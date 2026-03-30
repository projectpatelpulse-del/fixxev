const mongoose = require('mongoose');
require('dotenv').config();
const Order = require('./models/Order');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const orders = await Order.find({});
    console.log(`ALL ORDERS in DB: ${orders.length}`);
    orders.forEach(o => console.log(`ID: ${o.orderId}, Type: ${o.type}, Customer: ${o.customerName}`));
    process.exit(0);
}
check();
