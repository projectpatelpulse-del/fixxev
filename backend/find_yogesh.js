require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');
const Warehouse = require('./models/Warehouse');

async function findOrphan() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        const email = 'yogesh123@gmail.com';
        const admin = await Admin.findOne({ email });
        console.log('Admin match:', admin);

        if (admin) {
            const warehouse = await Warehouse.findById(admin.warehouseId);
            console.log('Associated Warehouse:', warehouse);
        }

        process.exit(0);
    } catch (err) {
        console.error('Error:', err);
        process.exit(1);
    }
}

findOrphan();
