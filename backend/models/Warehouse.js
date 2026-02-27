const mongoose = require('mongoose');

const warehouseSchema = new mongoose.Schema({
    name: { type: String, required: true },
    location: {
        address: { type: String },
        city: { type: String },
        state: { type: String },
        zipCode: { type: String }
    },
    contactPerson: { type: String },
    phone: { type: String },
    capacity: { type: Number },
    description: { type: String },
    isActive: { type: Boolean, default: true }
}, { timestamps: true });

module.exports = mongoose.model('Warehouse', warehouseSchema);
