const mongoose = require('mongoose');

const stockMovementSchema = new mongoose.Schema({
    productId: { type: mongoose.Schema.Types.ObjectId, ref: 'NewProduct', required: true },
    fromWarehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    toWarehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    type: {
        type: String,
        enum: ['Restock', 'Purchase', 'Transfer', 'Sale', 'Adjustment', 'Return', 'Order Fulfillment', 'Bulk Adjustment', 'Request Fulfilled'],
        required: true
    },
    quantity: { type: Number, required: true },
    performedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'Admin' },
    notes: { type: String },
    referenceId: { type: String } // e.g., Order ID or Adjustment ID
}, { timestamps: true });

module.exports = mongoose.model('StockMovement', stockMovementSchema);
