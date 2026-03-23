const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const Category = require('./models/Category');
const NewProduct = require('./models/NewProduct');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const categories = await Category.find();
    console.log(`Total Categories: ${categories.length}`);
    for (const cat of categories) {
        const count = await NewProduct.countDocuments({ categoryId: cat._id });
        const countByName = await NewProduct.countDocuments({ categoryName: cat.name });
        console.log(`${cat.name}: ${count} (by ID), ${countByName} (by Name)`);
    }
    process.exit(0);
}
check();
