const express = require('express');
const router = express.Router();
const StockRequest = require('../models/StockRequest');
const Inventory = require('../models/Inventory');
const StockMovement = require('../models/StockMovement');
const NewProduct = require('../models/NewProduct');
const auth = require('../middleware/auth');

// Get all stock requests
router.get('/', auth, async (req, res) => {
    try {
        const { warehouseId } = req.query;
        let query = {};
        if (req.role === 'warehouse_admin' && req.warehouseId) {
            query.warehouseId = req.warehouseId;
        } else if (warehouseId) {
            query.warehouseId = warehouseId;
        }

        const requests = await StockRequest.find(query)
            .populate('productId', 'name image price')
            .populate('warehouseId', 'name')
            .populate('requestedBy', 'name')
            .populate('actionBy', 'name')
            .sort({ createdAt: -1 });

        res.json(requests);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create a stock request
router.post('/', auth, async (req, res) => {
    try {
        const { productId, quantity, notes } = req.body;

        if (req.role !== 'warehouse_admin' || !req.warehouseId) {
            return res.status(403).json({ error: 'Only warehouse admins can request stock' });
        }

        const stockRequest = new StockRequest({
            productId,
            warehouseId: req.warehouseId,
            quantity: parseInt(quantity),
            notes,
            requestedBy: req.admin._id
        });

        await stockRequest.save();
        res.status(201).json(stockRequest);
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Approve stock request (Mark as Approvedized/In-Transit)
router.patch('/:id/approve', auth, async (req, res) => {
    try {
        if (req.role !== 'super_admin') {
            return res.status(403).json({ error: 'Only super admins can approve requests' });
        }

        const request = await StockRequest.findById(req.params.id);
        if (!request) return res.status(404).json({ error: 'Request not found' });
        if (request.status !== 'Pending') return res.status(400).json({ error: 'Request is already processed' });

        const { actionNotes } = req.body;

        // Update Request Status to Approved
        request.status = 'Approved';
        request.actionBy = req.admin._id;
        request.actionNotes = actionNotes;
        await request.save();

        res.json({ message: 'Request approved', request });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Ship stock request (Mark as Shipped)
router.patch('/:id/ship', auth, async (req, res) => {
    try {
        if (req.role !== 'super_admin') {
            return res.status(403).json({ error: 'Only super admins can ship requests' });
        }

        const request = await StockRequest.findById(req.params.id);
        if (!request) return res.status(404).json({ error: 'Request not found' });
        if (request.status !== 'Approved') return res.status(400).json({ error: 'Request must be Approved before shipping' });

        const { actionNotes } = req.body;

        // Update Request Status to Shipped
        request.status = 'Shipped';
        request.actionBy = req.admin._id;
        if (actionNotes) request.actionNotes = (request.actionNotes ? request.actionNotes + '; ' : '') + actionNotes;
        await request.save();

        res.json({ message: 'Request marked as shipped', request });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Complete stock request (Update Inventory)
router.patch('/:id/complete', auth, async (req, res) => {
    try {
        if (req.role !== 'super_admin') {
            return res.status(403).json({ error: 'Only super admins can complete requests' });
        }

        const request = await StockRequest.findById(req.params.id);
        if (!request) return res.status(404).json({ error: 'Request not found' });
        if (request.status === 'Completed') return res.status(400).json({ error: 'Request is already completed' });
        if (request.status === 'Rejected') return res.status(400).json({ error: 'Cannot complete a rejected request' });
        if (request.status === 'Pending') return res.status(400).json({ error: 'Approve or Ship the request before completion' });

        const { actionNotes } = req.body;

        // 1. Update/Create Inventory for the target warehouse
        let inventory = await Inventory.findOne({
            productId: request.productId,
            warehouseId: request.warehouseId
        });

        if (!inventory) {
            inventory = new Inventory({
                productId: request.productId,
                warehouseId: request.warehouseId,
                quantity: 0
            });
        }

        inventory.quantity += request.quantity;
        await inventory.save();

        // 2. Log Movement
        const movement = new StockMovement({
            productId: request.productId,
            toWarehouseId: request.warehouseId,
            type: 'Request Fulfilled',
            quantity: request.quantity,
            notes: `Completion for Request #${request._id}. ${actionNotes || ''}`,
            performedBy: req.admin._id
        });
        await movement.save();

        // 3. Update Global Stock Count
        const allInventory = await Inventory.find({ productId: request.productId });
        const totalStock = allInventory.reduce((acc, curr) => acc + curr.quantity, 0);
        await NewProduct.findByIdAndUpdate(request.productId, { stock: totalStock });

        // 4. Update Request Status to Completed
        request.status = 'Completed';
        request.actionBy = req.admin._id;
        if (actionNotes) request.actionNotes = (request.actionNotes ? request.actionNotes + '; ' : '') + actionNotes;
        await request.save();

        res.json({ message: 'Request marked as completed and inventory updated', request });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

// Reject stock request
router.patch('/:id/reject', auth, async (req, res) => {
    try {
        if (req.role !== 'super_admin') {
            return res.status(403).json({ error: 'Only super admins can reject requests' });
        }

        const request = await StockRequest.findById(req.params.id);
        if (!request) return res.status(404).json({ error: 'Request not found' });

        const { actionNotes } = req.body;

        request.status = 'Rejected';
        request.actionBy = req.admin._id;
        request.actionNotes = actionNotes;
        await request.save();

        res.json({ message: 'Request rejected', request });
    } catch (err) {
        res.status(400).json({ error: err.message });
    }
});

module.exports = router;
