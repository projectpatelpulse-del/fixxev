const mongoose = require('mongoose');

const purchaseSchema = new mongoose.Schema({
    purchaseId: {
        type: String,
        required: true,
        unique: true,
        default: () => `PUR-${Date.now()}`
    },
    supplierName: { type: String, required: true },
    companyName: { type: String },
    gstNumber: { type: String },
    items: [{
        productId: { type: mongoose.Schema.Types.ObjectId, ref: 'NewProduct', required: true },
        name: { type: String, required: true },
        quantity: { type: Number, required: true },
        unitCost: { type: Number, required: true },
        totalCost: { type: Number, required: true }
    }],
    totalAmount: { type: Number, required: true },
    paymentStatus: {
        type: String,
        enum: ['Paid', 'Pending', 'Partial'],
        default: 'Paid'
    },
    purchaseDate: { type: Date, default: Date.now },
    invoiceNumber: { type: String },
    notes: { type: String },
    // New fields to store invoice/proforma custom details
    invoiceDetails: {
        type: Map,
        of: mongoose.Schema.Types.Mixed,
        default: {}
    },
    warehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    storeId: { type: mongoose.Schema.Types.ObjectId, ref: 'Franchise' },
    createdAt: { type: Date, default: Date.now }
});

module.exports = mongoose.model('Purchase', purchaseSchema);
