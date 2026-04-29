const mongoose = require('mongoose');
require('dotenv').config();

async function checkCounts() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        const Category = require('../models/Category');
        const NewProduct = require('../models/NewProduct');

        const categories = await Category.find().sort({ name: 1 });
        const allProducts = await NewProduct.find();

        console.log('\n--- Category-wise Product Counts ---');
        
        let categoryCounts = {};
        let assignedIds = new Set();

        for (const cat of categories) {
            const catId = cat._id.toString();
            const catName = cat.name;
            const targetName = catName.toLowerCase().trim();

            const catProds = allProducts.filter(p => {
                const pCatId = p.categoryId ? p.categoryId.toString() : null;
                const pCatName = p.categoryName ? p.categoryName.toLowerCase().trim() : null;
                return pCatId === catId || (pCatName && pCatName === targetName);
            });

            console.log(`${catName.padEnd(35)} : ${catProds.length}`);
            
            catProds.forEach(p => assignedIds.add(p._id.toString()));
        }

        const unassigned = allProducts.filter(p => !assignedIds.has(p._id.toString()));

        console.log('-------------------------------------');
        console.log(`${'UNASSIGNED / OTHERS'.padEnd(35)} : ${unassigned.length}`);
        console.log(`${'TOTAL PRODUCTS'.padEnd(35)} : ${allProducts.length}`);
        console.log('-------------------------------------\n');

        if (unassigned.length > 0) {
            console.log('Common "Missing" Categories (Categories in products but not in Category table):');
            const missingCats = {};
            unassigned.forEach(p => {
                const name = p.categoryName || 'Unknown';
                missingCats[name] = (missingCats[name] || 0) + 1;
            });
            
            Object.entries(missingCats)
                .sort((a,b) => b[1] - a[1])
                .slice(0, 10)
                .forEach(([name, count]) => {
                    console.log(`- ${name.padEnd(30)} : ${count} products`);
                });
        }

        await mongoose.connection.close();
        process.exit(0);
    } catch (err) {
        console.error(err);
        process.exit(1);
    }
}

checkCounts();
