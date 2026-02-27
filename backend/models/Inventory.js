const mongoose = require('mongoose');

const inventorySchema = new mongoose.Schema({
    productId: { type: mongoose.Schema.Types.ObjectId, ref: 'NewProduct', required: true },
    warehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse', required: true },
    quantity: { type: Number, default: 0, min: 0 },
    binLocation: { type: String }, // e.g., "Aisle 1, Shelf B"
    minStockLevel: { type: Number, default: 10 },
    lastUpdated: { type: Date, default: Date.now }
}, { timestamps: true });

// Ensure uniqueness: One product entry per warehouse
inventorySchema.index({ productId: 1, warehouseId: 1 }, { unique: true });

module.exports = mongoose.model('Inventory', inventorySchema);
