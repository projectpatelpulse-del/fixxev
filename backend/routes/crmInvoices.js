const express = require('express');
const router = express.Router();
const { getNextSequence, peekNextSequence } = require('../utils/sequence');
const Order = require('../models/Order');
const CRMInvoice = require('../models/CRMInvoice');
const auth = require('../middleware/auth');


// Get next ID for a type
router.get('/next-id', auth, async (req, res) => {
    try {
        const { type } = req.query;
        if (!type) return res.status(400).json({ message: 'Type required' });

        const now = new Date();
        const year = now.getFullYear() % 100;
        const nextYear = (year + 1) % 100;
        const fyStr = now.getMonth() >= 3 ? 
            `${year.toString().padStart(2, '0')}${nextYear.toString().padStart(2, '0')}` : 
            `${(year-1).toString().padStart(2, '0')}${year.toString().padStart(2, '0')}`;
        
        const seqKey = `${type}-invoice-${fyStr}`;
        const seq = await peekNextSequence(seqKey);
        
        let id;
        if (type === 'Sales') {
            id = `FIXX/${fyStr}/${String(seq).padStart(3, '0')}`;
        } else {
            const typePrefix = type === 'Expense' ? 'EXP-' :
                           type === 'Delivery Challan' ? 'CH-' : 'BILL-';
            id = `${typePrefix}${String(seq).padStart(3, '0')}`;
        }
        res.json({ nextId: id });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create new invoice
router.post('/', auth, async (req, res) => {
    try {
        let invoiceId;
        const now = new Date();
        const year = now.getFullYear() % 100;
        const nextYear = (year + 1) % 100;
        const prevYear = (year - 1) % 100;
        const fyStr = now.getMonth() >= 3 ? 
            `${year.toString().padStart(2, '0')}${nextYear.toString().padStart(2, '0')}` : 
            `${prevYear.toString().padStart(2, '0')}${year.toString().padStart(2, '0')}`;
        
        const prefix = `FIXX/${fyStr}/`;

        if (req.body.type === 'Sales' || req.body.type === 'Expense' || req.body.type === 'Delivery Challan' || req.body.type === 'Bill To Supply') {
            const seqKey = `${req.body.type}-invoice-${fyStr}`;
            const seq = await getNextSequence(seqKey);
            
            if (req.body.type === 'Sales') {
                invoiceId = `${prefix}${String(seq).padStart(3, '0')}`;
            } else {
                const typePrefix = req.body.type === 'Expense' ? 'EXP-' :
                               req.body.type === 'Delivery Challan' ? 'CH-' : 'BILL-';
                invoiceId = `${typePrefix}${String(seq).padStart(3, '0')}`;
            }
        }
        
        const newInvoice = new CRMInvoice({
            ...req.body,
            invoiceId,
            warehouseId: req.warehouseId,
            franchiseId: req.storeId
        });
        const saved = await newInvoice.save();
        res.status(201).json(saved);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Get invoices by type
router.get('/', auth, async (req, res) => {
    try {
        const { type, customerName, invoiceId, startDate, endDate, status } = req.query;
        let query = {};
        if (type) query.type = type;
        if (customerName) query.customerName = { $regex: customerName, $options: 'i' };
        if (invoiceId) query.invoiceId = { $regex: invoiceId, $options: 'i' };
        if (status) query.status = status;
        
        // Date range filtering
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

        if (req.role === 'warehouse_admin' && req.warehouseId) query.warehouseId = req.warehouseId;
        if (req.role === 'franchise_admin' && req.storeId) query.franchiseId = req.storeId;

        let results = await CRMInvoice.find(query).sort({ createdAt: -1 });
        
        // If type is Sales or Delivery Challan, also include regular Customer Orders
        if (type === 'Sales' || type === 'Delivery Challan') {
            let orderQuery = { type: 'Customer' };
            if (customerName) orderQuery.customerName = { $regex: customerName, $options: 'i' };
            if (status) orderQuery.status = status;
            
            if (req.role === 'warehouse_admin' && req.warehouseId) orderQuery.warehouseId = req.warehouseId;
            if (req.role === 'franchise_admin' && req.storeId) orderQuery.franchiseId = req.storeId;

            // Date range for orders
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

            const orders = await Order.find(orderQuery).sort({ createdAt: 1 });

            const orderInvoices = [];
            for (const o of orders) {
                const details = o.invoiceDetails?.get('Proforma Invoice') || {};
                const challanDetails = o.invoiceDetails?.get('Delivery Challan') || {};
                
                let invoiceNo;
                if (type === 'Sales') {
                    invoiceNo = details?.invoiceNumber;
                    if (!invoiceNo) {
                        const orderDate = new Date(o.createdAt);
                        const year = orderDate.getFullYear() % 100;
                        const nextYear = (year + 1) % 100;
                        const prevYear = (year - 1) % 100;
                        const oFyStr = orderDate.getMonth() >= 3 ? 
                            `${year.toString().padStart(2, '0')}${nextYear.toString().padStart(2, '0')}` : 
                            `${prevYear.toString().padStart(2, '0')}${year.toString().padStart(2, '0')}`;

                        const seqKey = `Sales-invoice-${oFyStr}`;
                        const seq = await getNextSequence(seqKey);
                        invoiceNo = `FIXX/${oFyStr}/${String(seq).padStart(3, '0')}`;
                        
                        const newDetails = { ...details, invoiceNumber: invoiceNo };
                        await Order.updateOne(
                            { _id: o._id },
                            { $set: { [`invoiceDetails.Proforma Invoice`]: newDetails } }
                        );
                    }
                } else {
                    invoiceNo = challanDetails?.invoiceNumber;
                    if (!invoiceNo) {
                        const orderDate = new Date(o.createdAt);
                        const year = orderDate.getFullYear() % 100;
                        const nextYear = (year + 1) % 100;
                        const prevYear = (year - 1) % 100;
                        const oFyStr = orderDate.getMonth() >= 3 ? 
                            `${year.toString().padStart(2, '0')}${nextYear.toString().padStart(2, '0')}` : 
                            `${prevYear.toString().padStart(2, '0')}${year.toString().padStart(2, '0')}`;

                        const seqKey = `Delivery Challan-invoice-${oFyStr}`;
                        const seq = await getNextSequence(seqKey);
                        invoiceNo = `CH-${String(seq).padStart(3, '0')}`;
                        
                        const newChallanDetails = { ...challanDetails, invoiceNumber: invoiceNo };
                        await Order.updateOne(
                            { _id: o._id },
                            { $set: { [`invoiceDetails.Delivery Challan`]: newChallanDetails } }
                        );
                    }
                }
                
                let calculatedTotal = 0;
                let discountPercent = 0;
                let finalItems = o.items || [];
                const activeDetails = type === 'Sales' ? details : challanDetails;

                if (activeDetails?.customItems?.length > 0) {
                    finalItems = activeDetails.customItems;
                    const subtotalValue = activeDetails.customItems.reduce((sum, item) => {
                        const itemBase = (item.price || 0) * (item.quantity || 0);
                        const tax = itemBase * ((item.taxPercent || 18) / 100);
                        return sum + itemBase + tax;
                    }, 0);
                    discountPercent = parseFloat(activeDetails.discountPercent) || 0;
                    calculatedTotal = subtotalValue * (1 - discountPercent / 100);
                } else {
                    calculatedTotal = o.totalAmount;
                    finalItems = (o.items || []).map(item => ({
                        name: item.name,
                        hsn: '',
                        description: '',
                        quantity: item.quantity,
                        price: item.price,
                        taxPercent: 18,
                        taxType: 'GST',
                        total: (item.quantity || 1) * (item.price || 0)
                    }));
                }

                orderInvoices.push({
                    _id: o._id,
                    orderId: o.orderId,
                    invoiceId: invoiceNo,
                    displayOrderId: o.orderId,
                    displayInvoiceNo: invoiceNo,
                    customerName: o.customerName,
                    customerPhone: o.customerPhone,
                    customerEmail: o.customerEmail,
                    gstNumber: o.gstNumber,
                    billingAddress: o.billingAddress,
                    items: finalItems,
                    totalAmount: calculatedTotal,
                    discountPercent: discountPercent || 0,
                    paymentStatus: o.paymentStatus,
                    status: o.status,
                    date: o.createdAt,
                    type: type,
                    isOrder: true
                });
            }
            
            let filteredOrderInvoices = orderInvoices;
            if (invoiceId) {
                const regex = new RegExp(invoiceId, 'i');
                filteredOrderInvoices = orderInvoices.filter(inv => 
                    regex.test(inv.displayInvoiceNo) || regex.test(inv.orderId)
                );
            }
            
            results = [...results, ...filteredOrderInvoices].sort((a, b) => {
                const sortOrder = (type === 'Delivery Challan' ? 1 : -1);
                
                // Primary sort by Date
                const dateDiff = new Date(a.date) - new Date(b.date);
                if (dateDiff !== 0) return sortOrder * dateDiff;
                
                // Secondary sort by Invoice Number Suffix
                const getIvNum = (inv) => {
                    const str = String(inv.displayInvoiceNo || inv.invoiceId || '');
                    // Handle both '/' and '-' separators
                    const parts = str.includes('/') ? str.split('/') : str.split('-');
                    const last = parts.pop();
                    return parseInt(last) || 0;
                };
                
                return sortOrder * (getIvNum(a) - getIvNum(b));
            });
        }

        res.json(results);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Update invoice
router.put('/:id', auth, async (req, res) => {
    try {
        const updated = await CRMInvoice.findByIdAndUpdate(req.params.id, req.body, { new: true });
        res.json(updated);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete invoice
router.delete('/:id', auth, async (req, res) => {
    try {
        await CRMInvoice.findByIdAndDelete(req.params.id);
        res.json({ message: 'Deleted' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
