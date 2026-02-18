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
            // Fetch default admin (first one) for profile display since we lack auth context
            adminProfile
        ] = await Promise.all([
            Service.countDocuments(),
            Product.countDocuments(),
            TeamMember.countDocuments(),
            Blog.countDocuments(),
            Lead.find().sort({ createdAt: -1 }).limit(5),
            NewProduct.countDocuments(),
            NewProduct.countDocuments({ stock: { $lt: 10, $gt: 0 } }),
            NewProduct.countDocuments({ stock: 0 }),
            NewProduct.aggregate([
                { $group: { _id: null, total: { $sum: '$stock' } } }
            ]),
            Order.countDocuments(),
            Order.aggregate([
                { $match: { status: { $ne: 'Cancelled' } } },
                { $group: { _id: null, total: { $sum: '$totalAmount' } } }
            ]),
            Order.find().sort({ createdAt: -1 }).limit(5),
            NewProduct.aggregate([
                { $group: { _id: '$categoryName', count: { $sum: 1 } } }
            ]),
            Order.aggregate([
                { $group: { _id: '$source', count: { $sum: 1 } } }
            ]),
            Admin.findOne().select('-password')
        ]);

        const totalStock = totalStockValueResult.length > 0 ? totalStockValueResult[0].total : 0;
        const totalRevenue = totalRevenueResult.length > 0 ? totalRevenueResult[0].total : 0;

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

        // Mock notifications (real implementation would require Notification model)
        const notifications = [
            { id: 1, title: 'New Order', message: 'Order #1234 received', time: '5 mins ago', isRead: false },
            { id: 2, title: 'Low Stock', message: 'HyperDrive Motor is running low', time: '1 hour ago', isRead: false },
            { id: 3, title: 'New User', message: 'John Doe registered', time: '2 hours ago', isRead: true }
        ];

        // ... existing chart logic ...
        const leadsChartData = [];
        const revenueChartData = [];
        const ordersChartData = [];

        const today = new Date();
        for (let i = 6; i >= 0; i--) {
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
            // Old stats (User App)
            servicesCount,
            productsCount,
            teamCount,
            blogsCount,
            recentLeads,
            leadsChartData,

            // New Inventory Stats
            totalProducts: totalNewProducts,
            availableStock: totalStock,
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
            notifications
        });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
