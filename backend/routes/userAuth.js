const express = require('express');
const router = express.Router();
const User = require('../models/User');
const jwt = require('jsonwebtoken');

// Signup
router.post('/signup', async (req, res) => {
    try {
        const { name, email, password, isGoogleUser, googleId } = req.body;

        let user = await User.findOne({ email });
        if (user) {
            return res.status(400).send({ error: 'User already exists' });
        }

        user = new User({
            ...req.body,
            name: req.body.name || email.split('@')[0],
        });

        await user.save();
        const token = jwt.sign({ _id: user._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
        res.status(201).send({ user, token });
    } catch (e) {
        res.status(400).send(e.message);
    }
});

// Login
router.post('/login', async (req, res) => {
    try {
        const { email, password } = req.body;
        const user = await User.findOne({ email });

        if (!user) {
            return res.status(401).send({ error: 'Invalid login credentials' });
        }

        if (user.isGoogleUser && !password) {
            // Handle google user login without password (frontend should handle tokens)
            // We'll trust this for now or implement token verification
            const token = jwt.sign({ _id: user._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
            return res.send({ user, token });
        }

        if (!(await user.comparePassword(password))) {
            return res.status(401).send({ error: 'Invalid login credentials' });
        }

        const token = jwt.sign({ _id: user._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
        res.send({ user, token });
    } catch (e) {
        res.status(400).send(e.message);
    }
});

// Google Link / Login
router.post('/google', async (req, res) => {
    try {
        const { email, name, googleId, profileImage } = req.body;
        let user = await User.findOne({ email });

        if (!user) {
            user = new User({
                ...req.body,
                isGoogleUser: true
            });
            await user.save();
        } else {
            // Existing user found - update/merge google info
            if (!user.googleId) {
                user.googleId = googleId;
                user.isGoogleUser = true;
                if (profileImage && !user.profileImage) user.profileImage = profileImage;
                await user.save();
            }
        }

        const token = jwt.sign({ _id: user._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
        res.send({ user, token });
    } catch (e) {
        res.status(400).send(e.message);
    }
});

// Update Profile (After Google Login)
router.post('/update-profile', async (req, res) => {
    try {
        const { email, phone, password } = req.body;
        const user = await User.findOne({ email });

        if (!user) {
            return res.status(404).send({ error: 'User not found' });
        }

        console.log('Update Profile Request for:', email);
        console.log('Update Data:', req.body);

        const fieldsToUpdate = [
            'name', 'phone', 'profileImage', 'password', 'designation', 'gstin',
            'businessName', 'billingAddress', 'city', 'state', 'zipCode',
            'shippingAddress', 'shippingCity', 'shippingState', 'shippingZip', 'sameAsBilling'
        ];

        fieldsToUpdate.forEach(field => {
            if (req.body[field] !== undefined) {
                user[field] = req.body[field];
            }
        });

        await user.save();
        console.log('User profile updated successfully in DB');

        // Cleanup: Remove old/duplicate fields that are no longer in schema
        await User.updateOne(
            { _id: user._id },
            { $unset: { photoURL: 1, displayName: 1, phoneNumber: 1 } }
        );

        // Fetch fresh user to return clean object
        const cleanUser = await User.findById(user._id);

        // Return fresh user data
        const token = jwt.sign({ _id: cleanUser._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
        res.send({ user: cleanUser, token });
    } catch (e) {
        res.status(400).send(e.message);
    }
});

module.exports = router;
