const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const warehouseSchema = new mongoose.Schema({
    name: { type: String, required: true },
    location: {
        address: { type: String },
        city: { type: String },
        state: { type: String },
        zipCode: { type: String }
    },
    adminEmail: { type: String },
    adminPassword: { type: String },
    contactPerson: { type: String },
    phone: { type: String },
    gstNumber: { type: String },
    capacity: { type: Number },
    description: { type: String },
    isActive: { type: Boolean, default: true }
}, { timestamps: true });

// Hash password before saving
warehouseSchema.pre('save', async function () {
    if (!this.isModified('adminPassword') || !this.adminPassword) return;
    const salt = await bcrypt.genSalt(10);
    this.adminPassword = await bcrypt.hash(this.adminPassword, salt);
});

module.exports = mongoose.model('Warehouse', warehouseSchema);
