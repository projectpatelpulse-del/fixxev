const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const AdminSchema = new mongoose.Schema({
    name: { type: String, default: 'Admin' },
    email: { type: String, required: true, unique: true, default: 'admin@fixxev.com' },
    password: { type: String, required: true },
    profileImage: { type: String, default: '' },
    signatureUrl: { type: String, default: '' },
    designation: { type: String, default: 'Administrator' },
    phone: { type: String, default: '+91 98765 43210' },
    address: { type: String, default: 'Sector 44, Gurugram, Haryana, India' },
    role: {
        type: String,
        enum: ['super_admin', 'warehouse_admin', 'franchise_admin'],
        default: 'super_admin'
    },
    warehouseId: { type: mongoose.Schema.Types.ObjectId, ref: 'Warehouse' },
    storeId: { type: mongoose.Schema.Types.ObjectId, ref: 'Franchise' },
    accountingDetails: {
        gstNumber: { type: String, default: '' },
        bankName: { type: String, default: '' },
        accountNumber: { type: String, default: '' },
        ifscCode: { type: String, default: '' },
        accountHolderName: { type: String, default: '' }
    },
    templates: [{
        name: { type: String },
        url: { type: String }
    }]
}, { timestamps: true });

// Hash password before saving
AdminSchema.pre('save', async function () {
    if (!this.isModified('password')) return;
    const salt = await bcrypt.genSalt(10);
    this.password = await bcrypt.hash(this.password, salt);
});

AdminSchema.methods.comparePassword = async function (candidatePassword) {
    return await bcrypt.compare(candidatePassword, this.password);
};

module.exports = mongoose.model('Admin', AdminSchema);
