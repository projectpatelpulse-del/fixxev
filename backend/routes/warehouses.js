const express = require('express');
const router = express.Router();
const Warehouse = require('../models/Warehouse');
const auth = require('../middleware/auth');

// Get all warehouses
router.get('/', async (req, res) => {
    try {
        const warehouses = await Warehouse.find().sort({ createdAt: -1 });
        res.json(warehouses);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create warehouse
router.post('/', auth, async (req, res) => {
    try {
        const warehouse = new Warehouse(req.body);
        await warehouse.save();
        res.status(201).json(warehouse);
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Update warehouse
router.put('/:id', auth, async (req, res) => {
    try {
        const warehouse = await Warehouse.findByIdAndUpdate(req.params.id, req.body, { new: true });
        res.json(warehouse);
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Delete warehouse (toggle active status)
router.delete('/:id', auth, async (req, res) => {
    try {
        const warehouse = await Warehouse.findById(req.params.id);
        if (!warehouse) return res.status(404).json({ error: 'Warehouse not found' });

        warehouse.isActive = !warehouse.isActive;
        await warehouse.save();
        res.json({ message: `Warehouse ${warehouse.isActive ? 'activated' : 'deactivated'}` });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

module.exports = router;
