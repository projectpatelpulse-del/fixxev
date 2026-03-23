const mongoose = require('mongoose');
const XLSX = require('xlsx');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');

async function importExcel() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('MongoDB Connected');

        const filePath = '/Users/patelpulseventures/Downloads/Fixxev 3/Fixxev/fixxev new product (1).xlsx';
        const workbook = XLSX.readFile(filePath);
        const data = XLSX.utils.sheet_to_json(workbook.Sheets[workbook.SheetNames[0]]);

        console.log(`Excel Rows: ${data.length}`);

        let imported = 0;
        let updated = 0;
        let categoriesCreated = 0;

        for (const row of data) {
            const name = (row['Product name'] || '').trim();
            const categoryExcelName = (row['Categories name '] || '').trim(); // Note the trailing space
            const image = (row['Product URL'] || '').trim();

            if (!name) continue;

            // 1. Ensure Category exists
            let category = await Category.findOne({ name: categoryExcelName });
            if (!category && categoryExcelName) {
                console.log(`Creating Category: ${categoryExcelName}`);
                category = new Category({
                    name: categoryExcelName,
                    description: `${categoryExcelName} imported from Excel`,
                    isActive: true
                });
                await category.save();
                categoriesCreated++;
            }

            // 2. Upsert Product
            let product = await NewProduct.findOne({ name });
            if (product) {
                // Update only if image is missing or different
                if (image && product.image !== image) {
                    product.image = image;
                    product.images = [image];
                    // Also update category link if needed
                    if (category && product.categoryId.toString() !== category._id.toString()) {
                        product.categoryId = category._id;
                        product.categoryName = category.name;
                    }
                    await product.save();
                    updated++;
                    // console.log(`Updated: ${name}`);
                }
            } else {
                // Create new
                product = new NewProduct({
                    name,
                    categoryId: category ? category._id : null,
                    categoryName: category ? category.name : categoryExcelName,
                    image,
                    images: image ? [image] : [],
                    price: 0,
                    stock: 100,
                    status: 'In Stock',
                    description: `Imported from Excel - ${categoryExcelName}`,
                    isActive: true
                });
                await product.save();
                imported++;
                // console.log(`Imported: ${name}`);
            }
        }

        console.log(`\nImport Summary:`);
        console.log(`- New Products: ${imported}`);
        console.log(`- Updated Products: ${updated}`);
        console.log(`- New Categories: ${categoriesCreated}`);

        await mongoose.connection.close();
        process.exit(0);
    } catch (err) {
        console.error('Import Error:', err);
        process.exit(1);
    }
}

importExcel();
