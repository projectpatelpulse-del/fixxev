const express = require('express');
const router = express.Router();
const Store = require('../models/Store');

// Get all stores
router.get('/', async (req, res) => {
    try {
        const stores = await Store.find().sort({ createdAt: -1 });
        res.json(stores);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create store
router.post('/', async (req, res) => {
    const store = new Store(req.body);
    try {
        const newStore = await store.save();
        res.status(201).json(newStore);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

module.exports = router;
