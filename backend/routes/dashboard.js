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
const Store = require('../models/Store');

router.get('/stats', async (req, res) => {
    try {
        const [
            servicesCount,
            productsCount,
            teamCount,
            blogsCount,
            recentLeads,
            totalNewProducts,
            lowStockCount,
            outOfStockCount,
            totalStockValueResult,
            totalOrders,
            totalRevenueResult,
            recentOrders,
            categoryBreakdownResult,
            orderSourceResult,
            adminProfile,
            lowStockItems,
            stockLevelItems,
            activeFranchises,
            warehouses,
            inStockCount
        ] = await Promise.all([
            Service.countDocuments(),
            Product.countDocuments(),
            TeamMember.countDocuments(),
            Blog.countDocuments(),
            Lead.find().sort({ createdAt: -1 }).limit(5),
            NewProduct.countDocuments(),
            NewProduct.countDocuments({ stock: { $lt: 30, $gt: 0 } }),
            NewProduct.countDocuments({ stock: { $lte: 0 } }),
            NewProduct.aggregate([
                { $group: { _id: null, total: { $sum: '$stock' } } }
            ]),
            Order.countDocuments(),
            Order.aggregate([
                { $match: { status: { $ne: 'Cancelled' } } },
                { $group: { _id: null, total: { $sum: '$totalAmount' } } }
            ]),
            Order.find().sort({ createdAt: -1, _id: -1 }).limit(10),
            NewProduct.aggregate([
                { $group: { _id: '$categoryName', count: { $sum: 1 } } }
            ]),
            Order.aggregate([
                { $group: { _id: '$source', count: { $sum: 1 } } }
            ]),
            Admin.findOne().select('-password'),
            NewProduct.find({ stock: { $lt: 30, $gt: 0 } }).limit(3),
            NewProduct.find().sort({ stock: 1 }).limit(4),
            Franchise.countDocuments({ status: 'Active' }),
            Store.countDocuments({ type: 'Warehouse' }),
            NewProduct.countDocuments({ stock: { $gte: 30 } })
        ]);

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

        const stockNotifications = lowStockItems.map(item => ({
            id: item._id,
            title: 'Low Stock',
            message: `${item.name} is running low`,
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
                Lead.countDocuments({ createdAt: { $gte: date, $lt: nextDate } }),
                Order.aggregate([
                    {
                        $match: {
                            createdAt: { $gte: date, $lt: nextDate },
                            status: { $ne: 'Cancelled' }
                        }
                    },
                    { $group: { _id: null, total: { $sum: '$totalAmount' } } }
                ]),
                Order.countDocuments({ createdAt: { $gte: date, $lt: nextDate } })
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
            warehouseCount: warehouses,
            notifications,
            stockLevelData: {
                current: totalStock,
                total: totalTargetStock,
                items: stockLevelItems.map(item => ({
                    name: item.name,
                    current: item.stock,
                    total: 100 // Target stock
                }))
            }
        });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
