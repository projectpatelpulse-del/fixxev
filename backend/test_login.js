const mongoose = require('mongoose');
const Admin = require('./models/Admin');
require('dotenv').config();

async function testLogin(email, password) {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to DB');

        const admin = await Admin.findOne({ email });
        if (!admin) {
            console.log('Admin not found:', email);
            process.exit();
        }

        console.log('Admin found:', admin.email);
        const isMatch = await admin.comparePassword(password);
        console.log('Login attempt:', password);
        console.log('Password match:', isMatch);

        process.exit();
    } catch (e) {
        console.error('Error:', e);
        process.exit(1);
    }
}

const email = process.argv[2] || 'admin@fixxev.com';
const password = process.argv[3] || 'Fixxev@456';

testLogin(email, password);
