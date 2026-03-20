require('dotenv').config();
const mongoose = require('mongoose');

mongoose.connect(process.env.MONGODB_URI)
.then(async () => {
    console.log('Connected to DB');
    const Admin = require('./models/Admin');
    const email = 'yogesh123@gmail.com';
    
    // Find the admin
    const admin = await Admin.findOne({ email });
    console.log('Found Admin:', admin);
    
    // Delete orphan admin
    if(admin) {
        await Admin.deleteOne({ email });
        console.log(`Deleted orphan admin with email: ${email}`);
    } else {
        console.log(`No admin found with email: ${email}`);
    }
    
    process.exit(0);
})
.catch(err => {
    console.error('Connection error:', err);
    process.exit(1);
});
