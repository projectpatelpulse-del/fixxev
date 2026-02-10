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
            name,
            email,
            password,
            isGoogleUser,
            googleId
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
                email,
                name,
                googleId,
                profileImage,
                isGoogleUser: true
            });
            await user.save();
        } else {
            user.googleId = googleId;
            user.isGoogleUser = true;
            if (profileImage) user.profileImage = profileImage;
            await user.save();
        }

        const token = jwt.sign({ _id: user._id.toString() }, process.env.JWT_SECRET || 'fixxev_secret');
        res.send({ user, token });
    } catch (e) {
        res.status(400).send(e.message);
    }
});

module.exports = router;
