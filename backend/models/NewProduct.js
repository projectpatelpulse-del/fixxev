const mongoose = require('mongoose');

const newProductSchema = new mongoose.Schema({
    name: { type: String, required: true },
    sku: { type: String, unique: true, sparse: true }, // Stock Keeping Unit - unique product code
    categoryId: { type: mongoose.Schema.Types.ObjectId, ref: 'Category', required: true },
    categoryName: { type: String, required: true }, // Cached name for easier display
    price: { type: Number, required: true },
    mrp: { type: Number },
    stock: { type: Number, default: 0 },
    minOrderQuantity: { type: Number, default: 1 },
    status: { type: String, enum: ['In Stock', 'Low Stock', 'Out of Stock'], default: 'In Stock' },
    image: { type: String },
    images: [{ type: String }],
    description: { type: String },
    features: [{ type: String }],
    subtitle: { type: String },
    hsn: { type: String },
    tax: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true }
}, { timestamps: true });

module.exports = mongoose.model('NewProduct', newProductSchema, 'new-products');
