require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');
const Warehouse = require('./models/Warehouse');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    
    // Check if yogesh123@gmail.com exists in ANY admin
    const admin = await Admin.findOne({ email: 'yogesh123@gmail.com' });
    console.log("Admin findOne yogesh123@gmail.com:", admin);
    
    // Check if yogesh123@gmail.com exists in ANY warehouse
    const wh = await Warehouse.findOne({ adminEmail: 'yogesh123@gmail.com' });
    console.log("Warehouse findOne yogesh123@gmail.com:", wh);
    
    process.exit(0);
}

check();
