const express = require('express');
const router = express.Router();
const Admin = require('../models/Admin');
const jwt = require('jsonwebtoken');

// Middleware to protect routes (optional for now as requested simple function)
const auth = require('../middleware/auth');

// Login
router.post('/login', async (req, res) => {
    try {
        console.log('Login request for:', req.body.email);
        const admin = await Admin.findOne({ email: req.body.email });
        if (!admin) {
            console.log('Admin not found for:', req.body.email);
            return res.status(401).send({ error: 'Invalid login credentials' });
        }

        const isMatch = await admin.comparePassword(req.body.password);
        console.log('Password match:', isMatch);

        if (!isMatch) {
            return res.status(401).send({ error: 'Invalid login credentials' });
        }

        const token = jwt.sign({ _id: admin._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret_key_2025');
        console.log('Login successful, token generated');
        res.send({ admin, token });
    } catch (e) {
        res.status(400).send(e);
    }
});

// Get Profile
router.get('/profile', auth, async (req, res) => {
    try {
        const admin = await Admin.findById(req.admin._id)
            .populate('warehouseId')
            .populate('storeId')
            .select('-password');
        res.send(admin);
    } catch (e) {
        res.status(500).send(e);
    }
});

// Update Profile (Name & Image)
router.patch('/profile', auth, async (req, res) => {
    const updates = Object.keys(req.body);
    const allowedUpdates = ['name', 'profileImage', 'role'];
    const isValidOperation = updates.every((update) => allowedUpdates.includes(update));

    if (!isValidOperation) {
        return res.status(400).send({ error: 'Invalid updates!' });
    }

    try {
        updates.forEach((update) => req.admin[update] = req.body[update]);
        await req.admin.save();
        res.send(req.admin);
    } catch (e) {
        res.status(400).send(e);
    }
});

// Change Password
router.post('/change-password', auth, async (req, res) => {
    try {
        const isMatch = await req.admin.comparePassword(req.body.oldPassword);
        if (!isMatch) {
            return res.status(400).send({ error: 'Current password does not match' });
        }
        req.admin.password = req.body.newPassword;
        await req.admin.save();
        res.send({ message: 'Password updated successfully' });
    } catch (e) {
        res.status(400).send(e);
    }
});

module.exports = router;
