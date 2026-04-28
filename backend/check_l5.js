const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const Category = require('./models/Category');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const cats = await Category.find({ name: 'L5' });
    console.log('L5 categories:', cats.length);
    cats.forEach(c => console.log(c._id, c.name, c.isActive));
    process.exit(0);
}
check();
