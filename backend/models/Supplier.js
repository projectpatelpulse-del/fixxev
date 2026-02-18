const mongoose = require('mongoose');

const supplierSchema = new mongoose.Schema({
    name: { type: String, required: true },
    contactPerson: { type: String },
    email: { type: String },
    phone: { type: String },
    address: { type: String },
    status: { type: String, enum: ['Active', 'Inactive'], default: 'Active' },
    suppliedCategories: [{ type: String }]
}, { timestamps: true });

module.exports = mongoose.model('Supplier', supplierSchema);
