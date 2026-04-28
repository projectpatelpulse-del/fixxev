const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const NewProduct = require('./models/NewProduct');
const Category = require('./models/Category');

async function debug() {
    await mongoose.connect(process.env.MONGODB_URI);
    const cat = await Category.findOne({ name: 'L5' });
    console.log('L5 category ID:', cat._id);
    const p = await NewProduct.findOne({ categoryName: 'L5' });
    console.log('Sample L5 product:', p.name, 'categoryId:', p.categoryId);
    const count = await NewProduct.countDocuments({ categoryName: 'L5', categoryId: { $ne: cat._id } });
    console.log('L5 products not linked to L5 ID:', count);
    process.exit(0);
}
debug();
