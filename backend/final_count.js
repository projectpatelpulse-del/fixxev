const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const NewProduct = require('./models/NewProduct');

async function count() {
    await mongoose.connect(process.env.MONGODB_URI);
    const total = await NewProduct.countDocuments();
    console.log(`Final Total Products: ${total}`);
    process.exit(0);
}
count();
