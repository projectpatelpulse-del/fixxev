const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');

async function fixLinks() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        const categories = await Category.find();
        let totalLinked = 0;

        for (const cat of categories) {
            // Aggressive: Update ALL products whose categoryName matches this category's name
            // but whose categoryId is not this category's ID.
            const result = await NewProduct.updateMany(
                { 
                    categoryName: cat.name,
                    categoryId: { $ne: cat._id }
                },
                { $set: { categoryId: cat._id } }
            );
            if (result.modifiedCount > 0) {
                console.log(`Updated ${result.modifiedCount} products for category: ${cat.name}`);
                totalLinked += result.modifiedCount;
            }
        }

        console.log(`Total products updated/linked: ${totalLinked}`);
        await mongoose.connection.close();
        process.exit(0);
    } catch (err) {
        console.error('Fix Links Error:', err);
        process.exit(1);
    }
}

fixLinks();
