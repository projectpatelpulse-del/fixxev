const express = require('express');
const router = express.Router();
const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');
const auth = require('../middleware/auth');
const optionalAuth = require('../middleware/optionalAuth');
const Inventory = require('../models/Inventory');

// Get all new products
router.get('/', optionalAuth, async (req, res) => {
    try {
        const { categoryId, categoryName, search, onlyActiveCategories, onlyMyProducts, stockStatus, page, limit } = req.query;
        let query = {};

        const pageNum = parseInt(page) || 1;
        const limitNum = limit ? parseInt(limit) : 0;
        const skip = limitNum ? (pageNum - 1) * limitNum : 0;

        const mongoose = require('mongoose');
        if (categoryId && mongoose.Types.ObjectId.isValid(categoryId)) {
            const cat = await Category.findById(categoryId);
            if (cat) {
                query.$or = [
                    { categoryId: new mongoose.Types.ObjectId(categoryId) },
                    { categoryName: cat.name },
                    { categoryId: categoryId }
                ];
            } else {
                query.categoryId = new mongoose.Types.ObjectId(categoryId);
            }
        } else if (categoryId) {
            query.categoryId = categoryId;
        } else if (categoryName) {
            query.categoryName = categoryName;
        }
        else if (onlyActiveCategories === 'true') {
            const activeCategories = await Category.find({ isActive: true }).select('_id');
            const activeCategoryIds = activeCategories.map(c => c._id);
            query.categoryId = { $in: activeCategoryIds };
        }

        if (search) {
            const words = search.trim().split(/\s+/).filter(w => w.length > 0);
            if (words.length > 0) {
                query.$and = words.map(word => ({
                    name: { $regex: word, $options: 'i' }
                }));
            }
        }

        // Inventory mapping and filtering for Admins
        let invMap = {};
        let isAdmin = false;

        if (req.role === 'warehouse_admin' && req.warehouseId) {
            isAdmin = true;
            const allInv = await Inventory.find({ warehouseId: req.warehouseId });
            allInv.forEach(item => {
                invMap[item.productId.toString()] = item.quantity;
            });
            let validIds = allInv.map(i => i.productId);
            if (stockStatus) {
                validIds = validIds.filter(id => {
                    const q = invMap[id.toString()] || 0;
                    if (stockStatus === 'Available Products') return q >= 30;
                    if (stockStatus === 'Low Stock') return q < 30 && q > 0;
                    if (stockStatus === 'Out of Stock') return q <= 0;
                    return true;
                });
            }
            if (onlyMyProducts === 'true' || stockStatus) {
                query._id = { $in: validIds };
            }
        } else if (req.role === 'franchise_admin' && req.storeId) {
            isAdmin = true;
            const Franchise = require('../models/Franchise');
            const franchise = await Franchise.findById(req.storeId);
            if (franchise && franchise.inventory) {
                franchise.inventory.forEach(item => {
                    if (item.product) {
                        invMap[item.product.toString()] = item.stock || 0;
                    }
                });
                let validIds = franchise.inventory.map(i => i.product);
                if (stockStatus) {
                    validIds = validIds.filter(id => {
                        const q = invMap[id.toString()] || 0;
                        if (stockStatus === 'Available Products') return q >= 30;
                        if (stockStatus === 'Low Stock') return q < 30 && q > 0;
                        if (stockStatus === 'Out of Stock') return q <= 0;
                        return true;
                    });
                }
                if (onlyMyProducts === 'true' || stockStatus) {
                    query._id = { $in: validIds };
                }
            } else if (onlyMyProducts === 'true' || stockStatus) {
                query._id = { $in: [] };
            }
        } else {
            if (stockStatus) {
                if (stockStatus === 'Available Products') {
                    query.stock = { $gte: 30 };
                } else if (stockStatus === 'Low Stock') {
                    query.stock = { $lt: 30, $gt: 0 };
                } else if (stockStatus === 'Out of Stock') {
                    query.stock = { $lte: 0 };
                }
            }
        }

        let products = await NewProduct.find(query)
            .sort({ createdAt: -1 })
            .skip(skip)
            .limit(limitNum)
            .lean();

        const total = await NewProduct.countDocuments(query);

        // Stats calculation
        let availableCount = 0;
        let lowStockCount = 0;
        let outOfStockCount = 0;

        if (isAdmin) {
            // Apply inventory stock to products
            products = products.map(p => ({
                ...p,
                stock: invMap[p._id.toString()] || 0
            }));

            // Stats from WHOLE inventory (consistent with existing behavior)
            Object.values(invMap).forEach(q => {
                if (q >= 30) availableCount++;
                else if (q > 0) lowStockCount++;
                else outOfStockCount++;
            });
        } else {
            // Super admin / User counts based on query (ignoring stockStatus for full accurate stats)
            let statsQuery = { ...query };
            delete statsQuery.stock;

            availableCount = await NewProduct.countDocuments({ ...statsQuery, stock: { $gte: 30 } });
            lowStockCount = await NewProduct.countDocuments({ ...statsQuery, stock: { $gt: 0, $lt: 30 } });
            outOfStockCount = await NewProduct.countDocuments({ ...statsQuery, stock: { $lte: 0 } });
        }

        res.json({
            products,
            total,
            availableProducts: availableCount,
            lowStockProducts: lowStockCount,
            outOfStockProducts: outOfStockCount
        });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Get a single product
router.get('/:id', async (req, res) => {
    try {
        const product = await NewProduct.findById(req.params.id);
        if (!product) return res.status(404).json({ message: 'Product not found' });
        res.json(product);
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create a new product
router.post('/', async (req, res) => {
    const resolvedHsn = (req.body.hsn ?? req.body.hsnCode ?? '').toString().trim();
    const product = new NewProduct({
        name: req.body.name,
        categoryId: req.body.categoryId,
        categoryName: req.body.categoryName,
        price: req.body.price,
        mrp: req.body.mrp,
        tax: req.body.tax,
        stock: req.body.stock,
        minOrderQuantity: req.body.minOrderQuantity || 1,
        status: req.body.status,
        image: req.body.image,
        images: req.body.images,
        description: req.body.description,
        features: req.body.features,
        subtitle: req.body.subtitle,
        hsn: resolvedHsn,
        isActive: req.body.isActive !== undefined ? req.body.isActive : true
    });

    try {
        const savedProduct = await product.save();
        res.status(201).json(savedProduct);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update a product
router.put('/:id', async (req, res) => {
    try {
        const updateData = { ...req.body };
        if ((updateData.hsn === undefined || updateData.hsn === null || String(updateData.hsn).trim() === '') && updateData.hsnCode !== undefined) {
            updateData.hsn = String(updateData.hsnCode).trim();
        } else if (updateData.hsn !== undefined && updateData.hsn !== null) {
            updateData.hsn = String(updateData.hsn).trim();
        }
        delete updateData.hsnCode;

        if (updateData.categoryId) {
            const mongoose = require('mongoose');
            const categoryIdString = String(updateData.categoryId);

            if (mongoose.Types.ObjectId.isValid(categoryIdString)) {
                updateData.categoryId = new mongoose.Types.ObjectId(categoryIdString);
            } else if (updateData.categoryName) {
                const category = await Category.findOne({ name: updateData.categoryName }).select('_id name');
                if (category) {
                    updateData.categoryId = category._id;
                    updateData.categoryName = category.name;
                } else {
                    delete updateData.categoryId;
                }
            } else {
                delete updateData.categoryId;
            }
        }

        const updatedProduct = await NewProduct.findByIdAndUpdate(
            req.params.id,
            { ...updateData, updatedAt: Date.now() },
            { new: true }
        );
        if (!updatedProduct) return res.status(404).json({ message: 'Product not found' });
        res.json(updatedProduct);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete a product
router.delete('/:id', async (req, res) => {
    try {
        const product = await NewProduct.findByIdAndDelete(req.params.id);
        if (!product) return res.status(404).json({ message: 'Product not found' });
        res.json({ message: 'Product deleted successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Toggle product active status
router.patch('/:id/toggle-status', async (req, res) => {
    try {
        const product = await NewProduct.findById(req.params.id);
        if (!product) return res.status(404).json({ message: 'Product not found' });
        product.isActive = !product.isActive;
        await product.save();
        res.json(product);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Seed initial products
router.post('/seed', async (req, res) => {
    const Category = require('../models/Category');
    try {
        const categories = await Category.find();
        if (categories.length === 0) {
            return res.status(400).json({ message: 'No categories found. Please seed categories first.' });
        }

        const findCat = (name) => categories.find(c => c.name === name) || categories[0];

        const initialProducts = [
            {
                name: 'HyperDrive EV Motor',
                categoryId: findCat('Motor')._id,
                categoryName: findCat('Motor').name,
                price: 12500,
                tax: 18,
                stock: 45,
                status: 'In Stock',
                image: 'https://images.unsplash.com/photo-1597766333608-278d91c84179?q=80&w=1000&auto=format&fit=crop',
                subtitle: 'High-torque brushless hub motor',
                description: 'The HyperDrive EV Motor delivers unprecedented efficiency and power for next-gen electric scooters. Designed with advanced thermal management and a weather-resistant casing.',
                features: ['3000W Peak Power', 'IP67 Waterproofing', '92% Energy Efficiency']
            },
            {
                name: 'Pro-Control EV Controller',
                categoryId: findCat('Controllers')._id,
                categoryName: findCat('Controllers').name,
                price: 4200,
                tax: 18,
                stock: 120,
                status: 'In Stock',
                image: 'https://images.unsplash.com/photo-1518770660439-4636190af475?q=80&w=1000&auto=format&fit=crop',
                subtitle: 'Precision power regulation',
                description: 'Advanced sine-wave controller for smooth acceleration and regenerative braking. Compatible with most 48V-72V battery systems.',
                features: ['Sine-wave technology', 'Overheat protection', 'Plug & Play connectors']
            },
            {
                name: 'Lithium-X Fast Charger',
                categoryId: findCat('Lithium Battery Charger 48/60/72V')._id,
                categoryName: findCat('Lithium Battery Charger 48/60/72V').name,
                price: 3800,
                tax: 18,
                stock: 15,
                status: 'Low Stock',
                image: 'https://images.unsplash.com/photo-1593941707882-a5bba14938c7?q=80&w=1000&auto=format&fit=crop',
                subtitle: 'Rapid 10A Smart Charger',
                description: 'Charge your lithium battery safely and quickly with our Lithium-X smart charger. Features auto-cutoff and cooling fans.',
                features: ['Intelligent auto-cutoff', 'Active cooling system', 'LED Charge Indicator']
            },
            {
                name: 'Safe-Stop Brake Pad Set',
                categoryId: findCat('Brake Pad')._id,
                categoryName: findCat('Brake Pad').name,
                price: 450,
                tax: 18,
                stock: 500,
                status: 'In Stock',
                image: 'https://images.unsplash.com/photo-1486262715619-67b85e0b08d3?q=80&w=1000&auto=format&fit=crop',
                subtitle: 'Ceramic composite brake pads',
                description: 'Ensure shorter stopping distances and long-lasting performance with our premium ceramic brake pads.',
                features: ['Low heat generation', 'Noise-free braking', 'Compatible with Disc Brakes']
            },
            {
                name: 'Smart-View Digital Meter',
                categoryId: findCat('Meter')._id,
                categoryName: findCat('Meter').name,
                price: 2100,
                tax: 18,
                stock: 0,
                status: 'Out of Stock',
                image: 'https://images.unsplash.com/photo-1542283084-3c87f4c7f070?q=80&w=1000&auto=format&fit=crop',
                subtitle: 'Full-color LCD Dashboard',
                description: 'Upgrade your scooter with a high-definition meter showing speed, battery, range, and turn indicators in bright sunlight.',
                features: ['Anti-glare screen', 'Battery health monitor', 'Easy installation']
            }
        ];

        for (const p of initialProducts) {
            await NewProduct.findOneAndUpdate(
                { name: p.name },
                { $set: p },
                { upsert: true, new: true }
            );
        }
        res.json({ message: '5 Premium Products seeded successfully!' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
