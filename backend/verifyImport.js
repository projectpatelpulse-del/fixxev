const mongoose = require('mongoose');
const XLSX = require('xlsx');
require('dotenv').config();

const NewProduct = require('./models/NewProduct');

async function verify() {
    await mongoose.connect(process.env.MONGODB_URI);
    const filePath = '/Users/patelpulseventures/Downloads/Fixxev 3/Fixxev/fixxev new product (1).xlsx';
    const workbook = XLSX.readFile(filePath);
    const data = XLSX.utils.sheet_to_json(workbook.Sheets[workbook.SheetNames[0]]);

    console.log(`Excel Rows: ${data.length}`);
    if (data.length > 0) console.log('Sample Row:', data[0]);

    let dbMatches = 0;
    let missing = 0;

    for (const row of data) {
        const name = (row['Product name'] || '').trim();
        const exists = await NewProduct.findOne({ name });
        if (exists) {
            dbMatches++;
        } else {
            missing++;
            console.log(`MISSING PRODUCT: "${name}"`);
        }
    }

    console.log(`\nAlready in DB: ${dbMatches}`);
    console.log(`Missing from DB: ${missing}`);

    const totalInDB = await NewProduct.countDocuments();
    console.log(`Total Products in Collection: ${totalInDB}`);

    await mongoose.connection.close();
}
verify();
