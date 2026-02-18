const mongoose = require('mongoose');

const storeSchema = new mongoose.Schema({
    name: { type: String, required: true },
    location: { type: String, required: true },
    type: { type: String, enum: ['Franchise', 'Offline', 'Warehouse'], default: 'Franchise' },
    managerName: { type: String },
    contact: { type: String },
    status: { type: String, enum: ['Active', 'Inactive'], default: 'Active' },
    inventoryCount: { type: Number, default: 0 }
}, { timestamps: true });

module.exports = mongoose.model('Store', storeSchema);
