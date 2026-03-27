const mongoose = require('mongoose');
require('dotenv').config();
const Order = require('./models/Order');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const orders = await Order.find({});
    console.log('Orders with invoiceDetails:');
    orders.forEach(o => {
        console.log(`- Order: ${o.orderId}`);
        console.log(`  Details: ${JSON.stringify(o.invoiceDetails)}`);
    });
    process.exit(0);
}

check();
