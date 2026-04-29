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
    expenseType: String,
    category: String,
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
        description: String,
        hsn: String,
        taxableValue: Number,
        cgstRate: Number,
        cgstAmount: Number,
        sgstRate: Number,
        sgstAmount: Number,
        igstRate: Number,
        igstAmount: Number
    }],
    totalAmount: Number,
    subTotal: Number,
    totalTax: Number,
    roundedOff: Number,
    placeOfSupply: String,
    dispatchDate: Date,
    orderDate: Date,
    challanType: String,
    status: {
        type: String,
        default: 'Pending'
    },
    paymentStatus: {
        type: String,
        default: 'Pending'
    },
    paymentMethod: {
        type: String,
        enum: ['Cash', 'Bank Transfer', 'Online/UPI', 'Card', 'Others'],
        default: 'Others'
    },
    referenceId: String,
    vehicleNumber: String,
    transportMode: String,
    purposeOfMovement: String, // e.g., Job Work, Stock Transfer, Supply on Approval
    notes: String,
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
