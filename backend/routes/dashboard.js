const express = require('express');
const router = express.Router();
const Service = require('../models/Service');
const Product = require('../models/Product');
const TeamMember = require('../models/TeamMember');
const Blog = require('../models/Blog');
const Lead = require('../models/Lead');
const NewProduct = require('../models/NewProduct');
const Order = require('../models/Order');
const Admin = require('../models/Admin');
const Franchise = require('../models/Franchise');
const Inventory = require('../models/Inventory');
const Warehouse = require('../models/Warehouse');
const auth = require('../middleware/auth');

router.get('/stats', auth, async (req, res) => {
    try {
        const { role, warehouseId, storeId } = req;

        // Define filters based on role
        let productFilter = {};
        let orderFilter = {};
        let inventoryFilter = {};
        let leadFilter = {};
        let warehouseFilter = {};
        let franchiseFilter = { status: 'Active' };

        if (role === 'warehouse_admin' && warehouseId) {
            inventoryFilter.warehouseId = warehouseId;
            orderFilter = { warehouseId: warehouseId };
            leadFilter = { _id: null };
            warehouseFilter = { _id: warehouseId };
            franchiseFilter = { _id: null };
        } else if (role === 'franchise_admin' && storeId) {
            orderFilter = { franchiseId: storeId };
            leadFilter = { _id: null };
            franchiseFilter = { _id: storeId };
        }

        const statsPromises = [
            Service.countDocuments(),
            Product.countDocuments(),
            TeamMember.countDocuments(),
            Blog.countDocuments(),
            Lead.find(leadFilter).sort({ createdAt: -1 }).limit(5),
            (role === 'warehouse_admin' && warehouseId) ? Inventory.countDocuments(inventoryFilter) :
                (role === 'franchise_admin' && storeId) ? Franchise.findById(storeId).then(f => f ? f.inventory.length : 0) :
                    NewProduct.countDocuments(),
            Order.countDocuments(orderFilter),
            Order.aggregate([
                { $match: { ...orderFilter, status: { $ne: 'Cancelled' } } },
                { $group: { _id: null, total: { $sum: '$totalAmount' } } }
            ]),
            Order.find(orderFilter).sort({ createdAt: -1, _id: -1 }).limit(10),
            NewProduct.aggregate([
                { $group: { _id: '$categoryName', count: { $sum: 1 } } }
            ]),
            Order.aggregate([
                { $match: orderFilter },
                { $group: { _id: '$source', count: { $sum: 1 } } }
            ]),
            Admin.findById(req.admin._id).select('-password'),
            Franchise.countDocuments(franchiseFilter),
            Warehouse.countDocuments(warehouseFilter)
        ];

        // Stock stats are handled differently for Warehouse Admins
        if (role === 'warehouse_admin') {
            statsPromises.push(
                Inventory.countDocuments({ ...inventoryFilter, quantity: { $lte: 30, $gt: 0 } }), // lowStockCount
                Inventory.countDocuments({ ...inventoryFilter, quantity: { $lte: 0 } }), // outOfStockCount
                Inventory.aggregate([
                    { $match: inventoryFilter },
                    { $group: { _id: null, total: { $sum: '$quantity' } } }
                ]), // totalStockValueResult (quantity)
                Inventory.countDocuments({ ...inventoryFilter, quantity: { $gt: 30 } }), // inStockCount
                Inventory.find({ ...inventoryFilter, quantity: { $lte: 30, $gt: 0 } }).populate('productId', 'name').limit(3), // lowStockItems
                Inventory.find(inventoryFilter).populate('productId', 'name').sort({ quantity: 1 }).limit(4) // stockLevelItems
            );
        } else if (role === 'franchise_admin' && storeId) {
            statsPromises.push(
                Franchise.findById(storeId).then(f => f ? f.inventory.filter(i => i.stock <= 30 && i.stock > 0).length : 0),
                Franchise.findById(storeId).then(f => f ? f.inventory.filter(i => i.stock <= 0).length : 0),
                Franchise.findById(storeId).then(f => {
                    const total = f ? f.inventory.reduce((sum, item) => sum + (item.stock || 0), 0) : 0;
                    return [{ total }];
                }),
                Franchise.findById(storeId).then(f => f ? f.inventory.filter(i => i.stock > 30).length : 0),
                Franchise.findById(storeId).populate('inventory.product').then(f => f ? f.inventory.filter(i => i.stock <= 30 && i.stock > 0).map(i => ({ ...i.toObject(), productId: i.product })).slice(0, 3) : []),
                Franchise.findById(storeId).populate('inventory.product').then(f => f ? [...f.inventory].sort((a, b) => a.stock - b.stock).map(i => ({ ...i.toObject(), productId: i.product })).slice(0, 4) : [])
            );
        } else {
            statsPromises.push(
                NewProduct.countDocuments({ stock: { $lt: 30, $gt: 0 } }),
                NewProduct.countDocuments({ stock: { $lte: 0 } }),
                NewProduct.aggregate([
                    { $group: { _id: null, total: { $sum: '$stock' } } }
                ]),
                NewProduct.countDocuments({ stock: { $gte: 30 } }),
                NewProduct.find({ stock: { $lt: 30, $gt: 0 } }).limit(3),
                NewProduct.find().sort({ stock: 1 }).limit(4)
            );
        }

        const results = await Promise.all(statsPromises);

        const [
            servicesCount, productsCount, teamCount, blogsCount, recentLeads,
            totalNewProducts, totalOrders, totalRevenueResult, recentOrders,
            categoryBreakdownResult, orderSourceResult, adminProfile,
            activeFranchises, warehousesCount,
            lowStockCount, outOfStockCount, totalStockValueResult, inStockCount,
            lowStockItemsResolved, stockLevelItemsResolved
        ] = results;

        const totalStock = totalStockValueResult.length > 0 ? totalStockValueResult[0].total : 0;
        const totalRevenue = totalRevenueResult.length > 0 ? totalRevenueResult[0].total : 0;
        const totalTargetStock = totalNewProducts * 100;

        // Format category data
        const categoryData = categoryBreakdownResult.map(c => ({
            name: c._id || 'Uncategorized',
            value: c.count
        })).sort((a, b) => b.value - a.value);

        // Format order source data
        const orderSourceData = orderSourceResult.map(s => ({
            name: s._id || 'Unknown',
            value: s.count
        })).sort((a, b) => b.value - a.value);

        // Helper for time ago
        const timeAgo = (date) => {
            const seconds = Math.floor((new Date() - new Date(date)) / 1000);
            let interval = seconds / 31536000;
            if (interval > 1) return Math.floor(interval) + " years ago";
            interval = seconds / 2592000;
            if (interval > 1) return Math.floor(interval) + " months ago";
            interval = seconds / 86400;
            if (interval > 1) return Math.floor(interval) + " days ago";
            interval = seconds / 3600;
            if (interval > 1) return Math.floor(interval) + " hours ago";
            interval = seconds / 60;
            if (interval > 1) return Math.floor(interval) + " mins ago";
            return "Just now";
        };

        // Real Notifications
        const orderNotifications = recentOrders.map(order => ({
            id: order._id,
            title: 'New Order',
            message: `Order #${order.orderId} received`,
            time: timeAgo(order.createdAt),
            isRead: false,
            type: 'order',
            data: order
        }));

        const stockNotifications = lowStockItemsResolved.map(item => ({
            id: item._id,
            title: 'Low Stock',
            message: `${item.productId?.name || item.name} is running low`,
            time: 'Alert',
            isRead: false,
            type: 'stock',
            data: item
        }));

        const notifications = [...orderNotifications, ...stockNotifications];

        const leadsChartData = [];
        const revenueChartData = [];
        const ordersChartData = [];

        const today = new Date();
        for (let i = 13; i >= 0; i--) {
            const date = new Date(today);
            date.setDate(date.getDate() - i);
            date.setHours(0, 0, 0, 0);

            const nextDate = new Date(date);
            nextDate.setDate(nextDate.getDate() + 1);

            const [leads, revenue, orders] = await Promise.all([
                Lead.countDocuments({ ...leadFilter, createdAt: { $gte: date, $lt: nextDate } }),
                Order.aggregate([
                    {
                        $match: {
                            createdAt: { $gte: date, $lt: nextDate },
                            status: { $ne: 'Cancelled' },
                            ...orderFilter
                        }
                    },
                    { $group: { _id: null, total: { $sum: '$totalAmount' } } }
                ]),
                Order.countDocuments({
                    ...orderFilter,
                    createdAt: { $gte: date, $lt: nextDate }
                })
            ]);

            leadsChartData.push(leads);
            revenueChartData.push(revenue.length > 0 ? revenue[0].total : 0);
            ordersChartData.push(orders);
        }

        res.json({
            servicesCount,
            productsCount,
            teamCount,
            blogsCount,
            recentLeads,
            leadsChartData,
            totalProducts: totalNewProducts,
            availableStock: inStockCount,
            totalQuantity: totalStock,
            lowStock: lowStockCount,
            outOfStock: outOfStockCount,
            totalOrders,
            totalRevenue,
            recentOrders,
            revenueChartData,
            ordersChartData,
            categoryData,
            orderSourceData,
            adminProfile: adminProfile || { name: 'Admin', role: 'Administrator' },
            activeFranchiseCount: activeFranchises,
            warehouseCount: warehousesCount,
            notifications,
            stockLevelData: {
                current: totalStock,
                total: totalTargetStock,
                items: stockLevelItemsResolved.map(item => ({
                    name: item.productId?.name || item.name,
                    current: item.quantity !== undefined ? item.quantity : item.stock,
                    total: 100 // Target stock
                }))
            }
        });
    } catch (err) {
        console.error('Dashboard Stats Error:', err);
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
