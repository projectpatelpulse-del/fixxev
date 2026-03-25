const express = require('express');
const router = express.Router();
const Admin = require('../models/Admin');
const Franchise = require('../models/Franchise');
const auth = require('../middleware/auth');

// Get all stores (Franchises from franchise app)
router.get('/', auth, async (req, res) => {
    try {
        let query = {};
        if (req.admin.role === 'franchise_admin') {
            query = { _id: req.admin.storeId };
        }
        const franchises = await Franchise.find(query).sort({ createdAt: -1 });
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
router.get('/:id', auth, async (req, res) => {
    try {
        if (req.admin.role === 'franchise_admin' && req.admin.storeId !== req.params.id) {
            return res.status(403).json({ message: 'Unauthorized: Access restricted to assigned franchise' });
        }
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
    try {
        const { adminEmail, adminPassword, ...franchiseData } = req.body;

        // Ensure email/password are set for Franchise/Franchiser compatibility
        const email = adminEmail || req.body.email;
        const password = adminPassword || req.body.password;

        if (!email || !password) {
            return res.status(400).json({ error: 'Admin email and password are required' });
        }

        // Check if admin email already exists in Admin collection
        const existingAdmin = await Admin.findOne({ email });
        if (existingAdmin) {
            return res.status(400).json({ error: 'Admin email already in use' });
        }

        const franchise = new Franchise({
            ...franchiseData,
            email,
            password
        });

        const newFranchise = await franchise.save();

        // Create franchise admin (This is what allows CRM login)
        const admin = new Admin({
            name: (franchiseData.ownerName || franchiseData.name || 'Franchise') + ' Admin',
            email: email,
            password: password,
            role: 'franchise_admin',
            storeId: newFranchise._id
        });
        await admin.save();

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

        // Notify franchise app via socket if inventory was updated
        if (req.body.inventory) {
            const io = req.app.get('io');
            if (io) {
                io.to(`franchise_${req.params.id}`).emit('notification', {
                    type: 'inventory_updated',
                    message: 'Your inventory has been updated by admin.',
                    timestamp: new Date()
                });
                console.log(`Inventory update notification sent to franchise_${req.params.id}`);
            }
        }

        res.json(updatedFranchise);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete store (Franchise)
router.delete('/:id', async (req, res) => {
    try {
        const franchise = await Franchise.findById(req.params.id);
        if (!franchise) {
            return res.status(404).json({ message: 'Franchise not found' });
        }

        // Build robust query to ensure admin is deleted
        const adminQueries = [{ storeId: req.params.id }];
        if (franchise.email) {
            adminQueries.push({ email: franchise.email });
        }

        // Force delete associated admin(s) first
        await Admin.deleteMany({ $or: adminQueries });

        // Then delete the franchise
        await Franchise.findByIdAndDelete(req.params.id);

        res.json({ message: 'Franchise and associated credentials deleted successfully' });
    } catch (err) {
        console.error('Delete store error:', err);
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
