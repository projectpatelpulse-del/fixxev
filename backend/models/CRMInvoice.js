const mongoose = require('mongoose');

const crmInvoiceSchema = new mongoose.Schema({
    invoiceId: {
        type: String,
        required: true,
        unique: true
    },
    type: {
        type: String,
        enum: ['Sales', 'Expense', 'Delivery Challan', 'Bill To Supply'],
        required: true
    },
    customerName: String,
    vendorName: String,
    partyName: String,
    customerPhone: String,
    gstNumber: String,
    billingAddress: String,
    shippingAddress: String,
    partyId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Party'
    },
    items: [{
        name: String,
        price: Number,
        quantity: Number,
        description: String
    }],
    totalAmount: Number,
    status: {
        type: String,
        default: 'Pending'
    },
    paymentStatus: {
        type: String,
        default: 'Pending'
    },
    date: {
        type: Date,
        default: Date.now
    },
    warehouseId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Warehouse'
    },
    franchiseId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Franchise'
    },
    createdAt: {
        type: Date,
        default: Date.now
    }
}, { timestamps: true });

module.exports = mongoose.model('CRMInvoice', crmInvoiceSchema);
