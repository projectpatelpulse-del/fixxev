const express = require('express');
const router = express.Router();
const { getNextSequence } = require('../utils/sequence');
const BillOfSupply = require('../models/BillOfSupply');
const Order = require('../models/Order');
const auth = require('../middleware/auth');

// ──────────────────────────────────────────
// POST /api/bill-of-supply
// Create a new Bill of Supply (optionally from an order)
// ──────────────────────────────────────────
router.post('/', auth, async (req, res) => {
    try {
        const now = new Date();
        const year = now.getFullYear() % 100;
        const nextYear = (year + 1) % 100;
        const prevYear = (year - 1) % 100;
        const fyStr = now.getMonth() >= 3
            ? `${year.toString().padStart(2, '0')}-${nextYear.toString().padStart(2, '0')}`
            : `${prevYear.toString().padStart(2, '0')}-${year.toString().padStart(2, '0')}`;

        const seqKey = `BOS-${fyStr}`;
        const seq = await getNextSequence(seqKey);
        const billId = `BOS-${fyStr}-${String(seq).padStart(4, '0')}`;

        // If generating from an order, load order details automatically
        let orderData = {};
        if (req.body.orderRef) {
            const order = await Order.findById(req.body.orderRef)
                .populate('partyId')
                .populate('franchiseId', 'name address city pincode gstNumber')
                .populate('warehouseId', 'name location gstNumber');
            if (order) {
                orderData = {
                    orderId: order.orderId,
                    partyName: req.body.partyName || order.customerName,
                    customerPhone: req.body.customerPhone || order.customerPhone,
                    customerEmail: req.body.customerEmail || order.customerEmail,
                    gstNumber: req.body.gstNumber || order.gstNumber,
                    billingAddress: req.body.billingAddress || order.billingAddress,
                    billingCity: req.body.billingCity || order.billingCity,
                    billingZip: req.body.billingZip || order.billingZip,
                    shippingAddress: req.body.shippingAddress || order.shippingAddress,
                    shippingCity: req.body.shippingCity || order.shippingCity,
                    shippingZip: req.body.shippingZip || order.shippingZip,
                    state: req.body.state || order.state,
                    items: req.body.items || order.items.map(item => ({
                        name: item.name,
                        hsn: '',
                        description: '',
                        quantity: item.quantity,
                        price: item.price,
                        totalAmount: item.quantity * item.price
                    })),
                    totalAmount: req.body.totalAmount || order.totalAmount,
                };
            }
        }

        const billData = {
            ...orderData,
            ...req.body,
            billId,
            warehouseId: req.warehouseId,
            franchiseId: req.storeId
        };

        const newBill = new BillOfSupply(billData);
        const saved = await newBill.save();
        res.status(201).json(saved);
    } catch (err) {
        console.error('BOS create error:', err);
        res.status(400).json({ message: err.message });
    }
});

// ──────────────────────────────────────────
// GET /api/bill-of-supply
// List BOS records + all Customer orders (for generation)
// ──────────────────────────────────────────
router.get('/', auth, async (req, res) => {
    try {
        const { partyName, billId, startDate, endDate, status, supplyPlace } = req.query;
        let query = {};
        console.log('BOS GET handler called by:', req.admin?._id || 'Unknown');

        if (partyName) query.partyName = { $regex: partyName, $options: 'i' };
        if (billId) query.billId = { $regex: billId, $options: 'i' };
        if (status) query.status = status;
        if (supplyPlace) query.supplyPlace = { $regex: supplyPlace, $options: 'i' };

        if (startDate || endDate) {
            query.date = {};
            if (startDate) {
                const [d, m, y] = startDate.split('-');
                query.date.$gte = new Date(y, m - 1, d);
            }
            if (endDate) {
                const [d, m, y] = endDate.split('-');
                const end = new Date(y, m - 1, d);
                end.setHours(23, 59, 59, 999);
                query.date.$lte = end;
            }
        }

        // Apply role filters for actual bills
        if (req.role === 'warehouse_admin' && req.warehouseId) query.warehouseId = req.warehouseId;
        if (req.role === 'franchise_admin' && req.storeId) query.storeId = req.storeId;

        // 1. Get actual BillOfSupply records
        const bills = await BillOfSupply.find(query).sort({ createdAt: -1 });

        // 2. Get all Customer orders and merge them in
        let orderQuery = { $or: [{ type: 'Customer' }, { type: { $exists: false } }] };
        if (partyName) orderQuery.customerName = { $regex: partyName, $options: 'i' };
        
        // If searching by billId, also check orderId for ungenerated records
        if (billId) orderQuery.orderId = { $regex: billId, $options: 'i' };
        if (supplyPlace) orderQuery.state = { $regex: supplyPlace, $options: 'i' };
        
        if (status) {
            if (status === 'Issued') {
                 orderQuery.status = { $in: ['Confirmed', 'Processing'] };
            } else if (status === 'Draft') {
                 orderQuery.status = 'Pending';
            } else {
                 orderQuery.status = status;
            }
        }

        if (req.role === 'warehouse_admin' && req.warehouseId) orderQuery.warehouseId = req.warehouseId;
        if (req.role === 'franchise_admin' && req.storeId) orderQuery.franchiseId = req.storeId;

        if (startDate || endDate) {
            orderQuery.createdAt = {};
            if (startDate) {
                const [d, m, y] = startDate.split('-');
                orderQuery.createdAt.$gte = new Date(y, m - 1, d);
            }
            if (endDate) {
                const [d, m, y] = endDate.split('-');
                const end = new Date(y, m - 1, d);
                end.setHours(23, 59, 59, 999);
                orderQuery.createdAt.$lte = end;
            }
        }

        const orders = await Order.find(orderQuery).sort({ createdAt: -1 });
        
        const bosOrderIds = new Set(bills.map(b => b.orderId).filter(Boolean));

        const orderEntries = orders.map(o => ({
            _id: o._id,
            orderId: o.orderId,
            billId: bosOrderIds.has(o.orderId) ? `BOS linked` : `From Order`,
            partyName: o.customerName,
            customerPhone: o.customerPhone,
            customerEmail: o.customerEmail,
            gstNumber: o.gstNumber,
            supplyPlace: o.state || '',
            billingAddress: [o.billingAddress, o.billingCity, o.billingZip].filter(Boolean).join(', '),
            shippingAddress: [o.shippingAddress, o.shippingCity, o.shippingZip].filter(Boolean).join(', '),
            state: o.state,
            items: o.items.map(item => ({
                name: item.name,
                hsn: '',
                description: '',
                quantity: item.quantity,
                price: item.price,
                discount: 0,
                uom: 'PCS',
                totalAmount: (item.quantity || 1) * (item.price || 0)
            })),
            totalAmount: o.totalAmount,
            status: o.status,
            date: o.createdAt,
            isOrder: true,
            hasBOS: bosOrderIds.has(o.orderId),
        }));

        const combined = [...bills, ...orderEntries]
            .sort((a, b) => new Date(b.date || b.createdAt) - new Date(a.date || a.createdAt));

        console.log(`RETURNING ${combined.length} TOTAL ITEMS for BOS`);
        res.json(combined);
    } catch (err) {
        console.error('BOS GET error:', err);
        res.status(500).json({ message: err.message });
    }
});



// ──────────────────────────────────────────
// GET /api/bill-of-supply/:id  (single bill)
// ──────────────────────────────────────────
router.get('/:id', auth, async (req, res) => {
    try {
        const bill = await BillOfSupply.findById(req.params.id);
        if (!bill) return res.status(404).json({ message: 'Bill not found' });
        res.json(bill);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// ──────────────────────────────────────────
// PUT /api/bill-of-supply/:id  (update)
// ──────────────────────────────────────────
router.put('/:id', auth, async (req, res) => {
    try {
        const updated = await BillOfSupply.findByIdAndUpdate(req.params.id, req.body, { new: true });
        if (!updated) return res.status(404).json({ message: 'Bill not found' });
        res.json(updated);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// ──────────────────────────────────────────
// DELETE /api/bill-of-supply/:id
// ──────────────────────────────────────────
router.delete('/:id', auth, async (req, res) => {
    try {
        await BillOfSupply.findByIdAndDelete(req.params.id);
        res.json({ message: 'Deleted successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
