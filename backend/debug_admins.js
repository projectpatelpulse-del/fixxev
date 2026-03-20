require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');

async function checkAdmins() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to Database');
        const admins = await Admin.find({});
        console.log('--- Current Admins ---');
        admins.forEach(admin => {
            console.log(`Email: ${admin.email}, Role: ${admin.role}, WarehouseId: ${admin.warehouseId}`);
        });
        console.log('----------------------');
        process.exit(0);
    } catch (err) {
        console.error('Error:', err);
        process.exit(1);
    }
}

checkAdmins();
