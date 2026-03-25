const express = require('express');
const router = express.Router();
const Admin = require('../models/Admin');
const Warehouse = require('../models/Warehouse');
const auth = require('../middleware/auth');

// Get all warehouses
router.get('/', auth, async (req, res) => {
    try {
        let query = {};
        if (req.role === 'warehouse_admin' && req.warehouseId) {
            query._id = req.warehouseId;
        }

        const warehouses = await Warehouse.find(query).sort({ createdAt: -1 });
        res.json(warehouses);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create warehouse
router.post('/', auth, async (req, res) => {
    try {
        const { adminEmail, adminPassword, ...warehouseData } = req.body;

        if (!adminEmail || !adminPassword) {
            return res.status(400).json({ error: 'Admin email and password are required' });
        }

        // Check if admin email already exists
        const existingAdmin = await Admin.findOne({ email: adminEmail });
        if (existingAdmin) {
            return res.status(400).json({ error: 'Admin email already in use' });
        }

        const warehouse = new Warehouse({
            ...warehouseData,
            adminEmail,
            adminPassword
        });
        await warehouse.save();

        // Create warehouse admin (This is still needed for authentication/login)
        const admin = new Admin({
            name: (warehouseData.name || 'Warehouse') + ' Admin',
            email: adminEmail,
            password: adminPassword,
            role: 'warehouse_admin',
            warehouseId: warehouse._id
        });
        await admin.save();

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

// Delete warehouse
router.delete('/:id', auth, async (req, res) => {
    try {
        const warehouse = await Warehouse.findById(req.params.id);
        if (!warehouse) return res.status(404).json({ error: 'Warehouse not found' });

        // Build robust query to ensure admin is deleted
        const adminQueries = [{ warehouseId: req.params.id }];
        if (warehouse.adminEmail) {
            adminQueries.push({ email: warehouse.adminEmail });
        }

        // Delete associated admin(s) first
        await Admin.deleteMany({ $or: adminQueries });

        // Then delete the warehouse
        await Warehouse.findByIdAndDelete(req.params.id);

        res.json({ message: 'Warehouse and associated credentials deleted successfully' });
    } catch (err) {
        console.error('Delete warehouse error:', err);
        res.status(500).json({ error: err.message });
    }
});

module.exports = router;
