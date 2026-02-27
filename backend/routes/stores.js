const express = require('express');
const router = express.Router();
const Franchise = require('../models/Franchise');

// Get all stores (Franchises from franchise app)
router.get('/', async (req, res) => {
    try {
        const franchises = await Franchise.find().sort({ createdAt: -1 });
        // Map any fields if necessary to match the CRM's expected format
        const stores = franchises.map(f => {
            // Calculate total inventory from the inventory array if it exists
            const totalStock = f.inventory ? f.inventory.reduce((sum, item) => sum + (item.stock || 0), 0) : 0;

            return {
                _id: f._id,
                name: f.name,
                location: f.location || f.city || 'Not specified',
                type: 'Franchise',
                status: f.status,
                inventoryCount: totalStock, // Now shows real stock count
                techCount: f.technicianCount || 0,
                ownerName: f.ownerName,
                email: f.email
            };
        });
        res.json(stores);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Get single franchise details with populated inventory
router.get('/:id', async (req, res) => {
    try {
        const franchise = await Franchise.findById(req.params.id)
            .populate('inventory.product');

        if (!franchise) {
            return res.status(404).json({ message: 'Franchise not found' });
        }
        res.json(franchise);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create store (Franchise)
router.post('/', async (req, res) => {
    const franchise = new Franchise(req.body);
    try {
        const newFranchise = await franchise.save();
        res.status(201).json(newFranchise);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update store (Franchise)
router.put('/:id', async (req, res) => {
    try {
        const updatedFranchise = await Franchise.findByIdAndUpdate(
            req.params.id,
            { $set: req.body },
            { new: true }
        );
        if (!updatedFranchise) {
            return res.status(404).json({ message: 'Franchise not found' });
        }
        res.json(updatedFranchise);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete store (Franchise)
router.delete('/:id', async (req, res) => {
    try {
        const franchise = await Franchise.findByIdAndDelete(req.params.id);
        if (!franchise) {
            return res.status(404).json({ message: 'Franchise not found' });
        }
        res.json({ message: 'Franchise deleted successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
