const mongoose = require('mongoose');
const Admin = require('./models/Admin');
require('dotenv').config();

async function checkAdmin() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to DB');
        const admin = await Admin.findOne({ email: 'admin@fixxev.com' });
        if (admin) {
            console.log('Admin found:', admin.email);
            console.log('Role:', admin.role);
            // We can't see the password directly, but we can check if it exists
            console.log('Password hash exists:', !!admin.password);
        } else {
            console.log('Admin NOT found in DB');
        }
        process.exit();
    } catch (e) {
        console.error('Error:', e);
        process.exit(1);
    }
}

checkAdmin();
