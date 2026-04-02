const express = require('express');
const router = express.Router();
const mongoose = require('mongoose');
const Order = require('../models/Order');
const Purchase = require('../models/Purchase');
const CRMInvoice = require('../models/CRMInvoice');
const NewProduct = require('../models/NewProduct');
const Inventory = require('../models/Inventory');
const auth = require('../middleware/auth');

// Middleware to enforce data scoping for warehouse admins
const scopeWarehouse = (req, res, next) => {
    if (req.role === 'warehouse_admin' && req.warehouseId) {
        req.query.warehouseId = req.warehouseId.toString();
    }
    next();
};

// Helper: parse date query params into a date range match filter
function buildDateMatch(startDate, endDate, dateField = 'createdAt') {
    const match = {};
    if (startDate || endDate) {
        match[dateField] = {};
        if (startDate) match[dateField].$gte = new Date(startDate);
        if (endDate) {
            const end = new Date(endDate);
            end.setHours(23, 59, 59, 999);
            match[dateField].$lte = end;
        }
    }
    return match;
}

// ─────────────────────────────────────────
//  GET /api/reports/party
//  Returns: per-party order summary
// ─────────────────────────────────────────
router.get('/party', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, partyId, warehouseId } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate);

        const matchStage = { ...dateMatch };
        if (partyId && mongoose.isValidObjectId(partyId)) {
            matchStage.partyId = new mongoose.Types.ObjectId(partyId);
        }
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        console.log('Party Report Match Stage:', JSON.stringify(matchStage, null, 2));

        const pipeline = [
            { $match: matchStage },
            {
                $group: {
                    _id: { customerName: '$customerName', partyId: '$partyId' },
                    totalRevenue: { $sum: '$totalAmount' },
                    orderCount: { $sum: 1 },
                    avgOrderValue: { $avg: '$totalAmount' },
                    completedOrders: {
                        $sum: { $cond: [{ $eq: ['$status', 'Completed'] }, 1, 0] }
                    },
                    cancelledOrders: {
                        $sum: { $cond: [{ $eq: ['$status', 'Cancelled'] }, 1, 0] }
                    },
                    lastOrderDate: { $max: '$createdAt' }
                }
            },
            { $sort: { totalRevenue: -1 } }
        ];

        const partyData = await Order.aggregate(pipeline);
        console.log(`Party Report Results: Found ${partyData.length} groups.`);

        // Totals
        const totalRevenue = partyData.reduce((s, p) => s + p.totalRevenue, 0);
        const totalOrders = partyData.reduce((s, p) => s + p.orderCount, 0);

        const data = partyData.map(p => ({
            partyId: p._id.partyId,
            customerName: p._id.customerName || 'Unknown',
            totalRevenue: p.totalRevenue,
            orderCount: p.orderCount,
            avgOrderValue: Math.round(p.avgOrderValue),
            completedOrders: p.completedOrders,
            cancelledOrders: p.cancelledOrders,
            lastOrderDate: p.lastOrderDate,
        }));

        res.json({
            totalRevenue,
            totalOrders,
            topParties: data.length,
            summary: {
                avgRevenuePerParty: data.length > 0 ? Math.round(totalRevenue / data.length) : 0
            },
            data
        });
    } catch (err) {
        console.error('Party Report Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/sales
//  Returns: day-wise sales breakdown
// ─────────────────────────────────────────
router.get('/sales', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate);
        const matchStage = { ...dateMatch, status: { $nin: ['Cancelled'] } };
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        const pipeline = [
            { $match: matchStage },
            {
                $group: {
                    _id: {
                        year: { $year: '$createdAt' },
                        month: { $month: '$createdAt' },
                        day: { $dayOfMonth: '$createdAt' }
                    },
                    totalRevenue: { $sum: '$totalAmount' },
                    orderCount: { $sum: 1 },
                    completedRevenue: {
                        $sum: { $cond: [{ $eq: ['$status', 'Completed'] }, '$totalAmount', 0] }
                    }
                }
            },
            { $sort: { '_id.year': 1, '_id.month': 1, '_id.day': 1 } }
        ];

        const dailyData = await Order.aggregate(pipeline);

        // Overall totals
        const allSales = await Order.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: null,
                    totalRevenue: { $sum: '$totalAmount' },
                    orderCount: { $sum: 1 },
                    completedRevenue: {
                        $sum: { $cond: [{ $eq: ['$status', 'Completed'] }, '$totalAmount', 0] }
                    }
                }
            }
        ]);

        const totals = allSales[0] || { totalRevenue: 0, orderCount: 0, completedRevenue: 0 };

        // Top selling products
        const topProducts = await Order.aggregate([
            { $match: matchStage },
            { $unwind: '$items' },
            {
                $group: {
                    _id: { productId: '$items.productId', name: '$items.name' },
                    totalQty: { $sum: '$items.quantity' },
                    totalRevenue: { $sum: { $multiply: ['$items.price', '$items.quantity'] } }
                }
            },
            { $sort: { totalRevenue: -1 } },
            { $limit: 10 }
        ]);

        const data = dailyData.map(d => ({
            date: `${d._id.year}-${String(d._id.month).padStart(2, '0')}-${String(d._id.day).padStart(2, '0')}`,
            totalRevenue: d.totalRevenue,
            orderCount: d.orderCount,
            completedRevenue: d.completedRevenue
        }));

        res.json({
            totalRevenue: totals.totalRevenue,
            totalOrders: totals.orderCount,
            completedRevenue: totals.completedRevenue,
            avgDailyRevenue: data.length > 0 ? Math.round(totals.totalRevenue / data.length) : 0,
            summary: {
                topProducts: topProducts.map(p => ({
                    name: p._id.name || 'Unknown',
                    totalQty: p.totalQty,
                    totalRevenue: p.totalRevenue
                }))
            },
            data
        });
    } catch (err) {
        console.error('Sales Report Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/expenses
//  Returns: purchase costs treated as expenses
// ─────────────────────────────────────────
router.get('/expenses', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate, 'purchaseDate');
        const matchStage = { ...dateMatch };
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        const pipeline = [
            { $match: matchStage },
            {
                $group: {
                    _id: {
                        year: { $year: '$purchaseDate' },
                        month: { $month: '$purchaseDate' },
                        day: { $dayOfMonth: '$purchaseDate' }
                    },
                    totalExpense: { $sum: '$totalAmount' },
                    purchaseCount: { $sum: 1 }
                }
            },
            { $sort: { '_id.year': 1, '_id.month': 1, '_id.day': 1 } }
        ];

        const dailyData = await Purchase.aggregate(pipeline);

        // Expense by supplier
        const bySupplier = await Purchase.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: '$supplierName',
                    totalExpense: { $sum: '$totalAmount' },
                    purchaseCount: { $sum: 1 }
                }
            },
            { $sort: { totalExpense: -1 } },
            { $limit: 10 }
        ]);

        const totals = await Purchase.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: null,
                    totalExpense: { $sum: '$totalAmount' },
                    purchaseCount: { $sum: 1 }
                }
            }
        ]);

        const t = totals[0] || { totalExpense: 0, purchaseCount: 0 };

        const data = dailyData.map(d => ({
            date: `${d._id.year}-${String(d._id.month).padStart(2, '0')}-${String(d._id.day).padStart(2, '0')}`,
            totalExpense: d.totalExpense,
            purchaseCount: d.purchaseCount
        }));

        res.json({
            totalExpense: t.totalExpense,
            totalPurchases: t.purchaseCount,
            avgDailyExpense: data.length > 0 ? Math.round(t.totalExpense / data.length) : 0,
            summary: {
                topSuppliers: bySupplier.map(s => ({
                    supplierName: s._id || 'Unknown',
                    totalExpense: s.totalExpense,
                    purchaseCount: s.purchaseCount
                }))
            },
            data
        });
    } catch (err) {
        console.error('Expenses Report Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/purchases
//  Returns: purchase history with breakdowns
// ─────────────────────────────────────────
router.get('/purchases', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate, 'purchaseDate');
        const matchStage = { ...dateMatch };
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        const purchases = await Purchase.find(matchStage)
            .populate('items.productId', 'name SKU')
            .sort({ purchaseDate: -1 })
            .limit(200);

        // Aggregated summary
        const summary = await Purchase.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: null,
                    totalAmount: { $sum: '$totalAmount' },
                    count: { $sum: 1 },
                    paidAmount: {
                        $sum: { $cond: [{ $eq: ['$paymentStatus', 'Paid'] }, '$totalAmount', 0] }
                    },
                    pendingAmount: {
                        $sum: { $cond: [{ $eq: ['$paymentStatus', 'Pending'] }, '$totalAmount', 0] }
                    }
                }
            }
        ]);

        const s = summary[0] || { totalAmount: 0, count: 0, paidAmount: 0, pendingAmount: 0 };

        const data = purchases.map(p => ({
            _id: p._id,
            purchaseId: p.purchaseId,
            supplierName: p.supplierName,
            companyName: p.companyName,
            invoiceNumber: p.invoiceNumber,
            totalAmount: p.totalAmount,
            paymentStatus: p.paymentStatus,
            purchaseDate: p.purchaseDate,
            itemCount: p.items.length,
            items: p.items.map(i => ({
                name: i.name,
                quantity: i.quantity,
                unitCost: i.unitCost,
                totalCost: i.totalCost
            }))
        }));

        res.json({
            totalAmount: s.totalAmount,
            totalPurchases: s.count,
            paidAmount: s.paidAmount,
            pendingAmount: s.pendingAmount,
            summary: {
                avgPurchaseValue: s.count > 0 ? Math.round(s.totalAmount / s.count) : 0
            },
            data
        });
    } catch (err) {
        console.error('Purchases Report Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/profit-loss
//  Returns: revenue vs expenses = profit/loss
// ─────────────────────────────────────────
router.get('/profit-loss', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId } = req.query;
        const orderDateMatch = buildDateMatch(startDate, endDate, 'createdAt');
        const purchaseDateMatch = buildDateMatch(startDate, endDate, 'purchaseDate');
        const expenseDateMatch = buildDateMatch(startDate, endDate, 'date');
        
        const orderMatch = { ...orderDateMatch, status: { $nin: ['Cancelled'] } };
        const purchaseMatch = { ...purchaseDateMatch };
        const expenseMatch = { ...expenseDateMatch, type: 'Expense' };

        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            orderMatch.warehouseId = new mongoose.Types.ObjectId(warehouseId);
            purchaseMatch.warehouseId = new mongoose.Types.ObjectId(warehouseId);
            expenseMatch.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        // Revenue from completed/non-cancelled orders
        const revenueAgg = await Order.aggregate([
            { $match: orderMatch },
            {
                $group: {
                    _id: {
                        year: { $year: '$createdAt' },
                        month: { $month: '$createdAt' }
                    },
                    revenue: { $sum: '$totalAmount' },
                    orderCount: { $sum: 1 }
                }
            },
            { $sort: { '_id.year': 1, '_id.month': 1 } }
        ]);

        // Expenses from purchases
        const expenseAgg = await Purchase.aggregate([
            { $match: purchaseMatch },
            {
                $group: {
                    _id: {
                        year: { $year: '$purchaseDate' },
                        month: { $month: '$purchaseDate' }
                    },
                    expense: { $sum: '$totalAmount' },
                    purchaseCount: { $sum: 1 }
                }
            },
            { $sort: { '_id.year': 1, '_id.month': 1 } }
        ]);

        // Additional operating expenses from expense invoices
        const invoiceExpenseAgg = await CRMInvoice.aggregate([
            { $match: expenseMatch },
            {
                $group: {
                    _id: {
                        year: { $year: '$date' },
                        month: { $month: '$date' }
                    },
                    expense: { $sum: '$totalAmount' },
                    expenseCount: { $sum: 1 }
                }
            },
            { $sort: { '_id.year': 1, '_id.month': 1 } }
        ]);

        // Total revenue & expense
        const totalRevenue = revenueAgg.reduce((s, r) => s + r.revenue, 0);
        const totalPurchase = expenseAgg.reduce((s, r) => s + r.expense, 0);
        const totalOtherExpense = invoiceExpenseAgg.reduce((s, r) => s + r.expense, 0);
        const totalExpense = totalPurchase + totalOtherExpense;
        const profit = totalRevenue - totalExpense;

        // Build monthly breakdown map
        const monthMap = {};
        for (const r of revenueAgg) {
            const key = `${r._id.year}-${String(r._id.month).padStart(2, '0')}`;
            if (!monthMap[key]) monthMap[key] = { month: key, revenue: 0, expense: 0, profit: 0, orderCount: 0, purchaseCount: 0 };
            monthMap[key].revenue += r.revenue;
            monthMap[key].orderCount += r.orderCount;
        }
        for (const e of expenseAgg) {
            const key = `${e._id.year}-${String(e._id.month).padStart(2, '0')}`;
            if (!monthMap[key]) monthMap[key] = { month: key, revenue: 0, expense: 0, purchaseExpense: 0, otherExpense: 0, profit: 0, orderCount: 0, purchaseCount: 0, expenseCount: 0 };
            monthMap[key].purchaseExpense += e.expense;
            monthMap[key].purchaseCount += e.purchaseCount;
        }
        for (const e of invoiceExpenseAgg) {
            const key = `${e._id.year}-${String(e._id.month).padStart(2, '0')}`;
            if (!monthMap[key]) monthMap[key] = { month: key, revenue: 0, expense: 0, purchaseExpense: 0, otherExpense: 0, profit: 0, orderCount: 0, purchaseCount: 0, expenseCount: 0 };
            monthMap[key].otherExpense += e.expense;
            monthMap[key].expenseCount += e.expenseCount;
        }
        const data = Object.values(monthMap).map(m => ({
            ...m,
            expense: m.purchaseExpense + m.otherExpense,
            profit: m.revenue - m.expense
        })).sort((a, b) => a.month.localeCompare(b.month));

        res.json({
            totalRevenue,
            totalPurchase,
            totalOtherExpense,
            totalExpense,
            profit,
            profitMargin: totalRevenue > 0 ? parseFloat(((profit / totalRevenue) * 100).toFixed(2)) : 0,
            summary: {
                isProfit: profit >= 0,
                revenueGrowth: 0 // Can be calculated with previous period
            },
            data
        });
    } catch (err) {
        console.error('Profit Loss Report Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/warehouse
//  Returns: Inventory levels, low stock alerts, and value
// ─────────────────────────────────────────
router.get('/warehouse', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId, search } = req.query;
        const orderDateMatch = buildDateMatch(startDate, endDate, 'createdAt');
        const purchaseDateMatch = buildDateMatch(startDate, endDate, 'purchaseDate');

        // 1. Get Stock In (Purchases) per product
        const purchaseMatch = { ...purchaseDateMatch };
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            purchaseMatch.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        const stockInAgg = await Purchase.aggregate([
            { $match: purchaseMatch },
            { $unwind: '$items' },
            {
                $group: {
                    _id: '$items.productId',
                    totalIn: { $sum: '$items.quantity' }
                }
            }
        ]);

        // 2. Get Stock Out (Orders) per product
        const orderMatch = { ...orderDateMatch, status: { $nin: ['Cancelled'] } };
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            orderMatch.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        const stockOutAgg = await Order.aggregate([
            { $match: orderMatch },
            { $unwind: '$items' },
            {
                $group: {
                    _id: '$items.productId',
                    totalOut: { $sum: '$items.quantity' }
                }
            }
        ]);

        // Convert to maps for easy lookup
        const stockInMap = new Map();
        stockInAgg.forEach(i => {
            if (i._id) stockInMap.set(i._id.toString(), i.totalIn);
        });

        const stockOutMap = new Map();
        stockOutAgg.forEach(i => {
            if (i._id) stockOutMap.set(i._id.toString(), i.totalOut);
        });

        // 3. Get Inventory & Product baseline
        let results = [];
        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            // WH Specific: Use Inventory model for current quantity
            results = await Inventory.find({ warehouseId: new mongoose.Types.ObjectId(warehouseId) })
                .populate('productId')
                .lean();
        } else {
            // Global view: Use all products with stock > 0 OR filtered by search
            const productQuery = {};
            if (search && search.trim().length > 0) {
                productQuery.$or = [
                    { name: { $regex: search, $options: 'i' } },
                    { hsn: { $regex: search, $options: 'i' } }
                ];
            }
            const products = await NewProduct.find(productQuery).lean();
            results = products.map(p => ({ productId: p, quantity: p.stock || 0 }));
        }

        // 4. Combine movement + calculate totals
        let totalStockCount = 0;
        let lowStockItems = 0;
        let outOfStockItems = 0;
        let totalInventoryValue = 0;

        const data = results.map(r => {
            const p = r.productId || {}; // Populated product
            if (search && search.trim().length > 0) {
                 const searchMatch = (p.name?.toLowerCase().includes(search.toLowerCase()) || 
                                     p.hsn?.toLowerCase().includes(search.toLowerCase()));
                 if (!searchMatch) return null;
            }

            const productIdStr = p._id?.toString();
            const inStock = stockInMap.get(productIdStr) || 0;
            const outStock = stockOutMap.get(productIdStr) || 0;
            const currentQty = r.quantity || 0;
            const price = p.price || 0;
            const value = currentQty * price;

            totalStockCount += currentQty;
            totalInventoryValue += value;
            if (currentQty <= 0) outOfStockItems++;
            else if (currentQty < (p.lowStockThreshold || 10)) lowStockItems++;

            let status = 'Available';
            if (currentQty <= 0) status = 'Out of Stock';
            else if (currentQty < (p.lowStockThreshold || 10)) status = 'Low Stock';

            return {
                productId: p._id,
                productName: p.name || 'Unknown Item',
                sku: p.hsn || '-',
                quantity: currentQty,
                inStock: inStock,
                outStock: outStock,
                status: status,
                price: price,
                value: value
            };
        }).filter(item => item !== null);

        res.json({
            totalStock: totalStockCount,
            lowStock: lowStockItems,
            outOfStock: outOfStockItems,
            inventoryValue: totalInventoryValue,
            data: data.sort((a, b) => b.quantity - a.quantity)
        });

    } catch (err) {
        console.error('Warehouse Report Error:', err);
        res.status(500).json({ 
            error: 'Backend processing error', 
            details: err.message 
        });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/sales-detailed
// ─────────────────────────────────────────
router.get('/sales-detailed', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId, customerId, customerName } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate);
        const matchStage = { ...dateMatch };

        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }

        if (customerId && mongoose.isValidObjectId(customerId)) {
            matchStage.partyId = new mongoose.Types.ObjectId(customerId);
        } else if (customerName) {
            // Case where partyId is null/missing (common for manual entry orders)
            matchStage.customerName = customerName;
            matchStage.partyId = { $in: [null, undefined] };
        }

        const pipeline = [
            { $match: matchStage },
            { $unwind: '$items' },
            {
                $project: {
                    invoiceNumber: '$orderId',
                    customerName: 1,
                    productName: '$items.name',
                    quantity: '$items.quantity',
                    price: '$items.price',
                    total: { $multiply: ['$items.price', '$items.quantity'] },
                    date: '$createdAt',
                    status: 1,
                    paymentMode: { $ifNull: ['$source', 'Offline'] },
                    // Assuming GST is 18% if not specified
                    gst: { $literal: 18 },
                    gstAmount: { 
                        $divide: [{ $multiply: [{ $multiply: ['$items.price', '$items.quantity'] }, 18] }, 118] 
                    }
                }
            },
            { $sort: { date: -1 } }
        ];

        const data = await Order.aggregate(pipeline);

        // Totals
        const summary = await Order.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: null,
                    totalSales: { $sum: '$totalAmount' },
                    totalOrders: { $sum: 1 },
                    // Approx GST: totalSales * 18 / 118
                    totalGST: { $sum: { $divide: [{ $multiply: ['$totalAmount', 18] }, 118] } }
                }
            }
        ]);

        const s = summary[0] || { totalSales: 0, totalOrders: 0, totalGST: 0 };

        res.json({
            totalSales: s.totalSales,
            totalGST: s.totalGST,
            totalOrders: s.totalOrders,
            data
        });
    } catch (err) {
        console.error('Sales Detailed Error:', err);
        res.status(500).json({ error: err.message });
    }
});

// ─────────────────────────────────────────
//  GET /api/reports/purchase-detailed
// ─────────────────────────────────────────
router.get('/purchase-detailed', auth, scopeWarehouse, async (req, res) => {
    try {
        const { startDate, endDate, warehouseId, supplierId } = req.query;
        const dateMatch = buildDateMatch(startDate, endDate, 'purchaseDate');
        const matchStage = { ...dateMatch };

        if (warehouseId && mongoose.isValidObjectId(warehouseId)) {
            matchStage.warehouseId = new mongoose.Types.ObjectId(warehouseId);
        }
        // If searching by supplier name or such (Purchase model uses supplierName string usually)
        if (supplierId) {
            matchStage.supplierName = supplierId; // or use a regex/id if needed
        }

        const pipeline = [
            { $match: matchStage },
            { $unwind: '$items' },
            {
                $project: {
                    invoiceNumber: '$invoiceNumber',
                    supplierName: 1,
                    productName: '$items.name',
                    quantity: '$items.quantity',
                    price: '$items.unitCost',
                    total: '$items.totalCost',
                    gst: { $literal: 18 },
                    gstAmount: { 
                        $divide: [{ $multiply: ['$items.totalCost', 18] }, 118] 
                    },
                    date: '$purchaseDate',
                    paymentStatus: 1,
                    paymentMode: { $ifNull: ['$notes', 'Bank Transfer'] } // Placeholder for payment mode
                }
            },
            { $sort: { date: -1 } }
        ];

        const data = await Purchase.aggregate(pipeline);

        // Summary
        const summary = await Purchase.aggregate([
            { $match: matchStage },
            {
                $group: {
                    _id: null,
                    totalPurchase: { $sum: '$totalAmount' },
                    totalOrders: { $sum: 1 },
                    totalGST: { $sum: { $divide: [{ $multiply: ['$totalAmount', 18] }, 118] } }
                }
            }
        ]);

        const s = summary[0] || { totalPurchase: 0, totalGST: 0, totalOrders: 0 };

        res.json({
            totalPurchase: s.totalPurchase,
            totalGST: s.totalGST,
            totalOrders: s.totalOrders,
            data
        });
    } catch (err) {
        console.error('Purchase Detailed Error:', err);
        res.status(500).json({ error: err.message });
    }
});

module.exports = router;
