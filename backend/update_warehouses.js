const mongoose = require('mongoose');
const Warehouse = require('./models/Warehouse');
const Admin = require('./models/Admin');
require('dotenv').config();

const updateWarehouses = async () => {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to MongoDB');

        const warehouses = await Warehouse.find({ adminEmail: { $exists: false } });
        console.log(`Found ${warehouses.length} warehouses to update`);

        for (const w of warehouses) {
            const email = `admin_${w.name.toLowerCase().replace(/\s+/g, '_')}@fixxev.com`;
            const password = 'Fixxev@123';

            w.adminEmail = email;
            w.adminPassword = password; // Will be hashed by pre-save hook
            await w.save();
            console.log(`Updated warehouse: ${w.name} with email: ${email}`);

            // Also ensure there is an Admin user for it
            const existingAdmin = await Admin.findOne({ email });
            if (!existingAdmin) {
                const admin = new Admin({
                    name: w.name + ' Admin',
                    email: email,
                    password: password,
                    role: 'warehouse_admin',
                    warehouseId: w._id
                });
                await admin.save();
                console.log(`Created admin user for: ${w.name}`);
            }
        }

        process.exit(0);
    } catch (err) {
        console.error('Error updating warehouses:', err);
        process.exit(1);
    }
};

updateWarehouses();
