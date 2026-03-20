const mongoose = require('mongoose');

const stockRequestSchema = new mongoose.Schema({
    productId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'NewProduct',
        required: true
    },
    warehouseId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Warehouse',
        required: true
    },
    quantity: {
        type: Number,
        required: true
    },
    status: {
        type: String,
        enum: ['Pending', 'Approved', 'Shipped', 'Completed', 'Rejected'],
        default: 'Pending'
    },
    notes: {
        type: String
    },
    requestedBy: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Admin'
    },
    actionBy: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Admin'
    },
    actionNotes: {
        type: String
    }
}, { timestamps: true });

module.exports = mongoose.model('StockRequest', stockRequestSchema);
