const mongoose = require('mongoose');

const PartySchema = new mongoose.Schema({
    name: { type: String, required: true },
    designation: { type: String },
    gstin: { type: String },
    phone: { type: String },
    gstType: {
        type: String,
        enum: ['Unregistered/Consumer', 'Registered-Regular', 'Registered-Composition'],
        default: 'Unregistered/Consumer'
    },
    state: { type: String },
    email: { type: String },
    billingAddress: { type: String },
    shippingAddress: { type: String },
    openingBalance: { type: Number, default: 0 },
    balanceType: {
        type: String,
        enum: ['To Pay', 'To Receive'],
        default: 'To Receive'
    },
    additionalFields: { type: Map, of: String },
    createdAt: { type: Date, default: Date.now }
}, { timestamps: true });

module.exports = mongoose.model('Party', PartySchema);
