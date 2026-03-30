const mongoose = require('mongoose');

const BillOfSupplySchema = new mongoose.Schema({
    billId: {
        type: String,
        required: true,
        unique: true
    },
    orderId: { type: String }, // linked order ID (ORD-xxx)
    orderRef: { type: mongoose.Schema.Types.ObjectId, ref: 'Order' }, // optional DB ref

    // Party / Customer Info
    partyName: { type: String },
    partyId: { type: mongoose.Schema.Types.ObjectId, ref: 'Party' },
    customerPhone: { type: String },
    customerEmail: { type: String },
    gstNumber: { type: String },

    // Address
    billingAddress: { type: String },
    billingCity: { type: String },
    billingZip: { type: String },
    shippingAddress: { type: String },
    shippingCity: { type: String },
    shippingZip: { type: String },
    state: { type: String },

    // Supply details
    supplyPlace: { type: String },
    terms: { type: String, default: 'Due on Receipt' },

    // Items (no GST - bill of supply for exempt goods / unregistered)
    items: [{
        name: { type: String },
        hsn: { type: String },
        description: { type: String },
        quantity: { type: Number, default: 1 },
        price: { type: Number, default: 0 },
        totalAmount: { type: Number, default: 0 }
    }],

    totalAmount: { type: Number, default: 0 },
    discountAmount: { type: Number, default: 0 },
    notes: { type: String },

    status: {
        type: String,
        enum: ['Draft', 'Issued', 'Paid', 'Cancelled'],
        default: 'Draft'
    },

    date: { type: Date, default: Date.now },

    // Scope
    warehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    franchiseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Franchise' },

    createdAt: { type: Date, default: Date.now }
}, { timestamps: true });

module.exports = mongoose.model('BillOfSupply', BillOfSupplySchema);
