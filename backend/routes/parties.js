const express = require('express');
const router = express.Router();
const Party = require('../models/Party');
const auth = require('../middleware/auth');

// Get all parties
router.get('/', auth, async (req, res) => {
    try {
        const parties = await Party.find().sort({ name: 1 });
        res.json(parties);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Get a single party by ID
router.get('/:id', auth, async (req, res) => {
    try {
        const party = await Party.findById(req.params.id);
        if (!party) return res.status(404).json({ message: 'Party not found' });
        res.json(party);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create a new party
router.post('/', auth, async (req, res) => {
    const {
        name, designation, gstin, phone, gstType, state, email,
        billingAddress, shippingAddress, openingBalance,
        balanceType, additionalFields
    } = req.body;

    const party = new Party({
        name, designation, gstin, phone, gstType, state, email,
        billingAddress, shippingAddress, openingBalance,
        balanceType, additionalFields
    });

    try {
        const newParty = await party.save();
        res.status(201).json(newParty);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update a party
router.put('/:id', auth, async (req, res) => {
    try {
        const updatedParty = await Party.findByIdAndUpdate(
            req.params.id,
            req.body,
            { new: true }
        );
        res.json(updatedParty);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete a party
router.delete('/:id', auth, async (req, res) => {
    try {
        await Party.findByIdAndDelete(req.params.id);
        res.json({ message: 'Party deleted' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
