require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');
const Warehouse = require('./models/Warehouse');

async function testDelete() {
    await mongoose.connect(process.env.MONGODB_URI);

    // Create new
    const wh = new Warehouse({ name: 'Test WH', adminEmail: 'test_del@example.com', adminPassword: 'pass' });
    await wh.save();

    const admin = new Admin({
        name: 'Test Admin',
        email: 'test_del@example.com',
        password: 'pass',
        role: 'warehouse_admin',
        warehouseId: wh._id
    });
    await admin.save();

    // Delete simulating route
    const deletedWh = await Warehouse.findByIdAndDelete(wh._id.toString());
    console.log('Deleted WH:', deletedWh != null);

    const deleteResult = await Admin.deleteMany({ warehouseId: wh._id.toString() });
    console.log('Delete result Admin:', deleteResult);

    const checkAdmin = await Admin.findOne({ email: 'test_del@example.com' });
    console.log('Admin after deleteMany:', checkAdmin);

    process.exit(0);
}

testDelete();
