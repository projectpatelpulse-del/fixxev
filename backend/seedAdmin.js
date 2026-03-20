const mongoose = require('mongoose');
const Admin = require('./models/Admin');
require('dotenv').config();

const seedAdmin = async () => {
    try {
        await mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/fixxev');
        console.log('Connected to MongoDB');

        const admins = [
            { name: 'Master Admin', email: 'admin@fixxev.com', password: 'FixxEV@445' },
            { name: 'CRM Manager', email: 'crm@fixxev.com', password: 'FixxEV@445' }
        ];

        for (const adminData of admins) {
            const existingAdmin = await Admin.findOne({ email: adminData.email });
            if (existingAdmin) {
                console.log(`Admin ${adminData.email} already exists. Updating password...`);
                existingAdmin.password = adminData.password;
                await existingAdmin.save();
                console.log(`Admin ${adminData.email} password updated successfully`);
            } else {
                const admin = new Admin(adminData);
                await admin.save();
                console.log(`${adminData.name} (${adminData.email}) seeded successfully`);
            }
        }
        process.exit(0);
    } catch (err) {
        console.error('Error seeding admin:', err);
        process.exit(1);
    }
};

seedAdmin();
