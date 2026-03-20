const express = require('express');
const router = express.Router();
const Inventory = require('../models/Inventory');
const StockMovement = require('../models/StockMovement');
const NewProduct = require('../models/NewProduct');
const Warehouse = require('../models/Warehouse');
const auth = require('../middleware/auth');

// Get all inventory levels
router.get('/', auth, async (req, res) => {
    try {
        const { warehouseId, productId, onlyLowStock } = req.query;
        let query = {};

        if (req.role === 'warehouse_admin' && req.warehouseId) {
            query.warehouseId = req.warehouseId;
        } else if (warehouseId) {
            query.warehouseId = warehouseId;
        }

        if (productId) query.productId = productId;
        if (onlyLowStock === 'true') {
            query.$expr = { $lte: ['$quantity', '$minStockLevel'] };
        }

        const inventory = await Inventory.find(query)
            .populate('productId', 'name image price')
            .populate('warehouseId', 'name')
            .sort({ updatedAt: -1 });
        res.json(inventory);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Adjust stock (Increment/Decrement)
router.post('/adjust', auth, async (req, res) => {
    try {
        const { productId, warehouseId, quantity, type, notes, performedBy, binLocation } = req.body;

        if (req.role === 'warehouse_admin' && req.warehouseId.toString() !== warehouseId) {
            return res.status(403).json({ error: 'Unauthorized to adjust this warehouse' });
        }

        let inventory = await Inventory.findOne({ productId, warehouseId });

        if (!inventory) {
            inventory = new Inventory({ productId, warehouseId, quantity: 0, binLocation });
        } else if (binLocation !== undefined) {
            inventory.binLocation = binLocation;
        }

        inventory.quantity += quantity;

        if (inventory.quantity < 0) {
            return res.status(400).json({ error: 'Insufficient stock' });
        }

        await inventory.save();

        // Log movement
        const movement = new StockMovement({
            productId,
            toWarehouseId: warehouseId,
            type,
            quantity,
            notes,
            performedBy
        });
        await movement.save();

        // Update global product stock count
        const allInventory = await Inventory.find({ productId });
        const totalStock = allInventory.reduce((acc, curr) => acc + curr.quantity, 0);
        await NewProduct.findByIdAndUpdate(productId, { stock: totalStock });

        res.json({ inventory, movement });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Bulk adjust stock
router.post('/bulk-adjust', auth, async (req, res) => {
    try {
        const { warehouseId, items, type, notes, performedBy } = req.body;

        if (req.role === 'warehouse_admin' && req.warehouseId.toString() !== warehouseId) {
            return res.status(403).json({ error: 'Unauthorized to adjust this warehouse' });
        }
        // items: [{ productId, quantity, binLocation }]

        const movements = [];
        for (const item of req.body.items) {
            let inventory = await Inventory.findOne({ productId: item.productId, warehouseId });

            if (!inventory) {
                inventory = new Inventory({
                    productId: item.productId,
                    warehouseId,
                    quantity: 0,
                    binLocation: item.binLocation
                });
            } else if (item.binLocation !== undefined) {
                inventory.binLocation = item.binLocation;
            }

            inventory.quantity += item.quantity;
            await inventory.save();

            // Log movement
            const movement = new StockMovement({
                productId: item.productId,
                toWarehouseId: warehouseId,
                type: type || 'Bulk Adjustment',
                quantity: item.quantity,
                notes: notes || 'Bulk Operation',
                performedBy
            });
            await movement.save();
            movements.push(movement);

            // Update global product stock
            const allInventory = await Inventory.find({ productId: item.productId });
            const totalStock = allInventory.reduce((acc, curr) => acc + curr.quantity, 0);
            await NewProduct.findByIdAndUpdate(item.productId, { stock: totalStock });
        }

        res.json({ message: 'Bulk adjustment successful', count: movements.length });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Transfer stock between warehouses
router.post('/transfer', auth, async (req, res) => {
    try {
        const { productId, fromWarehouseId, toWarehouseId, quantity, notes, performedBy } = req.body;

        if (req.role === 'warehouse_admin' && req.warehouseId.toString() !== fromWarehouseId) {
            return res.status(403).json({ error: 'Unauthorized: Can only transfer from your own warehouse' });
        }

        // 1. Deduct from source
        let sourceInv = await Inventory.findOne({ productId, warehouseId: fromWarehouseId });
        if (!sourceInv || sourceInv.quantity < quantity) {
            return res.status(400).json({ error: 'Insufficient stock in source warehouse' });
        }
        sourceInv.quantity -= quantity;
        await sourceInv.save();

        // 2. Add to destination
        let destInv = await Inventory.findOne({ productId, warehouseId: toWarehouseId });
        if (!destInv) {
            destInv = new Inventory({ productId, warehouseId: toWarehouseId, quantity: 0 });
        }
        destInv.quantity += quantity;
        await destInv.save();

        // 3. Log movement
        const movement = new StockMovement({
            productId,
            fromWarehouseId,
            toWarehouseId,
            type: 'Transfer',
            quantity,
            notes,
            performedBy
        });
        await movement.save();

        res.json({ message: 'Transfer successful', movement });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Get movements history
router.get('/movements', auth, async (req, res) => {
    try {
        const { warehouseId, productId } = req.query;
        let query = {};

        let targetWarehouseId = warehouseId;
        if (req.role === 'warehouse_admin' && req.warehouseId) {
            targetWarehouseId = req.warehouseId.toString();
        }

        if (targetWarehouseId) {
            query.$or = [{ fromWarehouseId: targetWarehouseId }, { toWarehouseId: targetWarehouseId }];
        }
        if (productId) query.productId = productId;

        const movements = await StockMovement.find(query)
            .populate('productId', 'name image')
            .populate('fromWarehouseId', 'name')
            .populate('toWarehouseId', 'name')
            .populate('performedBy', 'name')
            .sort({ createdAt: -1 });
        res.json(movements);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

module.exports = router;
