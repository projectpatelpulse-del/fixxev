require('dotenv').config();
const mongoose = require('mongoose');
const Admin = require('./models/Admin');
const Warehouse = require('./models/Warehouse');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    try {
        const warehouse = new Warehouse({
            name: "Noida warehouse",
            location: { address: "noida" },
            contactPerson: "yogesh",
            phone: "+91 9979879797",
            gstNumber: "8789979072307070",
            adminEmail: "yogesh123@gmail.com",
            adminPassword: "password123"
        });
        await warehouse.save();

        const admin = new Admin({
            name: "Noida warehouse Admin",
            email: "yogesh123@gmail.com",
            password: "password123",
            role: "warehouse_admin",
            warehouseId: warehouse._id
        });
        await admin.save();
        console.log("Success! Warehouse and Admin created.");
    } catch (err) {
        console.error("Error creating:", err.message);
    }
    process.exit(0);
}

check();
