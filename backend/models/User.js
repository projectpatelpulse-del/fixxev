const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const UserSchema = new mongoose.Schema({
    name: { type: String, default: 'FixxEV User' },
    email: { type: String, required: true, unique: true },
    phone: { type: String },
    password: { type: String },
    profileImage: { type: String, default: '' },
    isGoogleUser: { type: Boolean, default: false },
    googleId: { type: String },
    businessName: { type: String },
    designation: { type: String },
    gstin: { type: String },
    billingAddress: { type: String },
    city: { type: String },
    state: { type: String },
    zipCode: { type: String },
    shippingAddress: { type: String },
    shippingCity: { type: String },
    shippingState: { type: String },
    shippingZip: { type: String },
    sameAsBilling: { type: Boolean, default: true }
}, { timestamps: true });

// Hash password before saving
UserSchema.pre('save', async function () {
    if (!this.isModified('password') || !this.password) return;
    const salt = await bcrypt.genSalt(10);
    this.password = await bcrypt.hash(this.password, salt);
});

UserSchema.methods.comparePassword = async function (candidatePassword) {
    if (!this.password) return false;
    return await bcrypt.compare(candidatePassword, this.password);
};

module.exports = mongoose.model('User', UserSchema);
