const mongoose = require('mongoose');

const OrderSchema = new mongoose.Schema({
    orderId: { type: String, required: true, unique: true },
    customerName: { type: String, required: true },
    source: {
        type: String,
        enum: ['Online', 'Franchise', 'Offline', 'Warehouse', 'Warehouse Request'],
        required: true
    },
    franchiseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Franchise' },
    warehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    type: {
        type: String,
        enum: ['Customer', 'Purchase'],
        default: 'Customer'
    },
    items: [{
        productId: { type: mongoose.Schema.Types.ObjectId, ref: 'NewProduct' },
        name: { type: String },
        hsn: { type: String },
        tax: { type: Number },
        taxRate: { type: Number },
        taxPercent: { type: Number },
        quantity: { type: Number, required: true },
        price: { type: Number, required: true },
        image: { type: String }
    }],
    totalAmount: { type: Number, required: true },
    status: {
        type: String,
        enum: ['Pending', 'Payment Received', 'Confirmed', 'Processing', 'Shipped', 'Completed', 'Cancelled'],
        default: 'Pending'
    },
    paymentStatus: { type: String, default: 'Pending' },
    customerPhone: { type: String },
    customerEmail: { type: String },
    designation: { type: String },
    gstNumber: { type: String },
    billingAddress: { type: String },
    billingCity: { type: String },
    billingZip: { type: String },
    shippingAddress: { type: String },
    shippingCity: { type: String },
    shippingZip: { type: String },
    state: { type: String },
    partyId: { type: mongoose.Schema.Types.ObjectId, ref: 'Party' },
    // New fields to store invoice/proforma custom details
    invoiceDetails: {
        type: Map,
        of: mongoose.Schema.Types.Mixed,
        default: {}
    },
    createdAt: { type: Date, default: Date.now },
}, { timestamps: true });

module.exports = mongoose.model('Order', OrderSchema);
