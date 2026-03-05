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
        const { categoryId, search, onlyActiveCategories, onlyMyProducts } = req.query;
        let query = {};

        if (categoryId) {
            query.categoryId = categoryId;
        } else if (onlyActiveCategories === 'true') {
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

        let products = await NewProduct.find(query).sort({ createdAt: -1 }).lean();

        // If warehouse admin, overlay their specific stock levels
        if (req.role === 'warehouse_admin' && req.warehouseId) {
            const inventory = await Inventory.find({ warehouseId: req.warehouseId });
            const invMap = {};
            inventory.forEach(item => {
                invMap[item.productId.toString()] = item.quantity;
            });

            products = products.map(p => ({
                ...p,
                stock: invMap[p._id.toString()] || 0
            }));

            if (onlyMyProducts === 'true') {
                products = products.filter(p => p.stock > 0);
            }
        } else if (req.role === 'franchise_admin' && req.storeId) {
            const Franchise = require('../models/Franchise');
            const franchise = await Franchise.findById(req.storeId);
            if (franchise && franchise.inventory) {
                const invMap = {};
                franchise.inventory.forEach(item => {
                    if (item.product) {
                        invMap[item.product.toString()] = item.stock;
                    }
                });

                products = products.map(p => ({
                    ...p,
                    stock: invMap[p._id.toString()] || 0
                }));
            } else {
                products = products.map(p => ({ ...p, stock: 0 }));
            }

            if (onlyMyProducts === 'true') {
                products = products.filter(p => p.stock > 0);
            }
        }

        res.json(products);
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
    const product = new NewProduct({
        name: req.body.name,
        categoryId: req.body.categoryId,
        categoryName: req.body.categoryName,
        price: req.body.price,
        mrp: req.body.mrp,
        stock: req.body.stock,
        status: req.body.status,
        image: req.body.image,
        images: req.body.images,
        description: req.body.description,
        features: req.body.features,
        subtitle: req.body.subtitle,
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
        const updatedProduct = await NewProduct.findByIdAndUpdate(
            req.params.id,
            { ...req.body, updatedAt: Date.now() },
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
                mrp: 15000,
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
                mrp: 5500,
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
                mrp: 4999,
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
                mrp: 750,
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
                mrp: 3200,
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
