require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');
const Warehouse = require('./models/Warehouse');

async function checkAll() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);

        const admins = await Admin.find({ email: /yogesh/i });
        console.log('Admins with yogesh:', admins);

        const warehouses = await Warehouse.find({ adminEmail: /yogesh/i });
        console.log('Warehouses with yogesh:', warehouses);

        process.exit(0);
    } catch (err) {
        console.error('Error:', err);
        process.exit(1);
    }
}

checkAll();
