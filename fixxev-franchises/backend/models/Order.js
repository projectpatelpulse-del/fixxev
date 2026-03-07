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
    type: {
        type: String,
        enum: ['Customer', 'Purchase'],
        default: 'Customer'
    },
    items: [{
        productId: { type: mongoose.Schema.Types.ObjectId, ref: 'NewProduct' },
        name: { type: String },
        quantity: { type: Number, required: true },
        price: { type: Number, required: true },
        image: { type: String }
    }],
    totalAmount: { type: Number, required: true },
    status: {
        type: String,
        enum: ['Pending', 'Confirmed', 'Processing', 'Shipped', 'Completed', 'Cancelled'],
        default: 'Pending'
    },
    paymentStatus: { type: String, default: 'Pending' },
    gstNumber: { type: String },
    billingAddress: {
        street: String,
        city: String,
        state: String,
        zipCode: String,
    },
    shippingAddress: {
        street: String,
        city: String,
        state: String,
        zipCode: String,
    },
    createdAt: { type: Date, default: Date.now },
}, { timestamps: true });

module.exports = mongoose.model('Order', OrderSchema);
