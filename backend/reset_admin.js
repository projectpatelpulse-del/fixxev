const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const Admin = require('./models/Admin');
require('dotenv').config();

async function resetAdmin() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to DB');

        let admin = await Admin.findOne({ email: 'admin@fixxev.com' });
        if (admin) {
            console.log('Found admin, resetting password...');
            admin.password = 'Fixxev@456';
            admin.role = 'super_admin'; // Correct the role too!
            admin.markModified('password');
            await admin.save();
            console.log('Password reset to Fixxev@456 and role set to super_admin');
        } else {
            console.log('Admin not found, creating new one...');
            const newAdmin = new Admin({
                email: 'admin@fixxev.com',
                password: 'Fixxev@456',
                role: 'super_admin',
                name: 'Main Admin'
            });
            await newAdmin.save();
            console.log('Created new Admin');
        }

        // Final verification
        const verified = await Admin.findOne({ email: 'admin@fixxev.com' });
        const match = await verified.comparePassword('Fixxev@456');
        console.log('Verification match:', match);

        process.exit();
    } catch (e) {
        console.error('Error:', e);
        process.exit(1);
    }
}

resetAdmin();
