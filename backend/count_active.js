const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const NewProduct = require('./models/NewProduct');

async function count() {
    await mongoose.connect(process.env.MONGODB_URI);
    const total = await NewProduct.countDocuments();
    const active = await NewProduct.countDocuments({ isActive: true });
    const inActive = await NewProduct.countDocuments({ isActive: false });
    const noIsActive = await NewProduct.countDocuments({ isActive: { $exists: false } });
    console.log(`Total: ${total}, Active: ${active}, InActive: ${inActive}, Missing isActive: ${noIsActive}`);
    process.exit(0);
}
count();
