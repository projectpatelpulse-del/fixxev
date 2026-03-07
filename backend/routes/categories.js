const express = require('express');
const router = express.Router();
const Category = require('../models/Category');

// Get all categories
router.get('/', async (req, res) => {
    try {
        const page = parseInt(req.query.page) || 1;
        const limit = parseInt(req.query.limit) || 20;
        const skip = (page - 1) * limit;

        const categories = await Category.find()
            .sort({ order: 1, createdAt: -1 })
            .skip(skip)
            .limit(limit)
            .lean();

        const NewProduct = require('../models/NewProduct');
        const categoriesWithCount = await Promise.all(categories.map(async (cat) => {
            const count = await NewProduct.countDocuments({ categoryId: cat._id });
            return { ...cat, count };
        }));

        const total = await Category.countDocuments();

        res.json({
            categories: categoriesWithCount,
            total,
            page,
            limit,
            totalPages: Math.ceil(total / limit)
        });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Create a new category
router.post('/', async (req, res) => {
    const category = new Category({
        name: req.body.name,
        description: req.body.description,
        image: req.body.image,
        isActive: req.body.isActive !== undefined ? req.body.isActive : true
    });

    try {
        const newCategory = await category.save();
        res.status(201).json(newCategory);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Update a category
router.put('/:id', async (req, res) => {
    try {
        const oldCategory = await Category.findById(req.params.id);
        if (!oldCategory) {
            return res.status(404).json({ message: 'Category not found' });
        }

        const updatedCategory = await Category.findByIdAndUpdate(
            req.params.id,
            { ...req.body, updatedAt: Date.now() },
            { new: true }
        );

        if (updatedCategory && updatedCategory.name !== oldCategory.name) {
            // Import models inside the route or at the top
            const NewProduct = require('../models/NewProduct');
            const Product = require('../models/Product');

            // Propagate name change to NewProduct (linked by ID)
            await NewProduct.updateMany(
                { categoryId: req.params.id },
                { $set: { categoryName: updatedCategory.name } }
            );

            // Propagate name change to legacy Product (linked by name string)
            await Product.updateMany(
                { category: oldCategory.name },
                { $set: { category: updatedCategory.name } }
            );
        }

        res.json(updatedCategory);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Delete a category
router.delete('/:id', async (req, res) => {
    try {
        const category = await Category.findByIdAndDelete(req.params.id);
        if (!category) {
            return res.status(404).json({ message: 'Category not found' });
        }
        res.json({ message: 'Category deleted successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Toggle category status
router.patch('/:id/toggle-status', async (req, res) => {
    try {
        const category = await Category.findById(req.params.id);
        if (!category) {
            return res.status(404).json({ message: 'Category not found' });
        }
        category.isActive = !category.isActive;
        category.updatedAt = Date.now();
        await category.save();
        res.json(category);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

// Seed categories
router.post('/seed', async (req, res) => {
    const categories = [
        { name: 'Brake System', icon: 'settings_input_component', description: 'Complete braking system components designed for safety and smooth vehicle control. Ensures reliable stopping performance for electric vehicles.' },
        { name: 'Brake Pad', icon: 'horizontal_split', description: 'High-quality brake pads built for strong grip and reduced wear. Provides efficient braking with longer durability.' },
        { name: 'Brake Shoe', icon: 'circle', description: 'Durable brake shoes engineered for drum brake systems. Delivers consistent braking performance and extended lifespan.' },
        { name: 'Brake Cable', icon: 'linear_scale', description: 'Strong and flexible brake cables ensuring smooth braking response. Designed for durability and accurate braking control.' },
        { name: 'Connectors', icon: 'electrical_services', description: 'Reliable electrical connectors for secure wiring connections. Ensures safe power transmission and stable EV performance.' },
        { name: 'Brake Drum Plates', icon: 'album', description: 'Precision-built drum plates supporting brake shoe assemblies. Provides strong braking support and vehicle safety.' },
        { name: 'Brake Levers', icon: 'speed', description: 'Ergonomic brake levers designed for smooth and quick braking operation. Enhances rider control and comfort.' },
        { name: 'Locks', icon: 'lock', description: 'Secure locking systems for vehicle safety and anti-theft protection. Manufactured for durability and long-term usage.' },
        { name: 'Controllers', icon: 'memory', description: 'Advanced EV controllers that regulate motor power and speed. Ensures efficient energy usage and smooth vehicle performance.' },
        { name: 'Switch', icon: 'toggle_on', description: 'High-quality electrical switches designed for reliable vehicle operations. Provides smooth functionality and long service life.' },
        { name: 'Throttles', icon: 'pan_tool_alt', description: 'Precision throttle controls for accurate speed regulation. Offers smooth acceleration and enhanced riding experience.' },
        { name: 'Mirrors', icon: 'visibility', description: 'Stylish and durable mirrors providing clear rear visibility. Improves safety while enhancing vehicle appearance.' },
        { name: 'Seal', icon: 'security', description: 'Premium quality seals designed to prevent dust and fluid leakage. Protects internal components and improves durability.' },
        { name: 'Electric Components', icon: 'power', description: 'Essential electrical parts required for efficient EV functioning. Designed for high performance and reliable operation.' },
        { name: 'Meter', icon: 'architecture', description: 'Digital and LED meters for accurate vehicle information display. Helps monitor speed, battery status, and performance data.' },
        { name: 'LED & Bulb', icon: 'lightbulb', description: 'Energy-efficient lighting solutions for EVs and scooters. Provides brighter illumination with longer life and low power consumption.' },
        { name: 'Bearing', icon: 'autorenew', description: 'High-strength bearings ensuring smooth wheel and motor rotation. Reduces friction and improves overall vehicle efficiency.' },
        { name: 'Motor', icon: 'hvac', description: 'Powerful hub motors designed for efficient electric vehicle performance. Provides strong torque and reliable riding experience.' },
        { name: 'Shocker & Tee', icon: 'vertical_align_center', description: 'Advanced suspension components ensuring comfortable and stable rides. Helps absorb road shocks and improves vehicle balance.' },
        { name: 'Footrest', icon: 'airline_seat_legroom_extra', description: 'Strong and stylish footrests designed for rider comfort. Built with durable materials for long-term reliability.' },
        { name: 'Hall Sensor & PCB', icon: 'developer_board', description: 'Precision sensors and circuit boards for accurate motor control. Ensures efficient communication between motor and controller.' },
        { name: 'Other Parts', icon: 'build', description: 'Essential supporting components required for EV assembly and maintenance. Completes vehicle functionality and enhances reliability.' },
        { name: 'Conversion Kit for Activa', icon: 'cached', description: 'Complete EV conversion kits designed for Activa scooters. Helps convert fuel vehicles into efficient electric vehicles.' },
        { name: 'Lead Acid Battery Charger 48 & 60V', icon: 'battery_charging_full', description: 'Reliable chargers designed for lead-acid EV batteries. Ensures safe charging with stable performance.' },
        { name: 'Lithium Battery Charger 48/60/72V', icon: 'bolt', description: 'Fast and efficient lithium battery charging solutions. Provides smart charging with battery protection features.' },
        { name: 'Rubber Parts', icon: 'layers', description: 'High-quality rubber components for vibration control and protection. Enhances comfort and improves component durability.' },
        { name: 'Wiring Set', icon: 'route', description: 'Complete wiring harness sets designed for easy installation. Ensures secure electrical connectivity and smooth power flow.' },
        { name: 'Brake Switch', icon: 'power_settings_new', description: 'Durable brake switches designed for responsive brake signal control. Improves braking safety and electrical reliability.' },
        { name: 'Iron Parts', icon: 'square_foot', description: 'Strong iron components used in vehicle structural assemblies. Provides stability, strength, and long-lasting performance.' },
        { name: 'Body Parts', icon: 'directions_car', description: 'Stylish and durable EV body panels and accessories. Enhances vehicle design while providing structural protection.' }
    ];

    try {
        for (const cat of categories) {
            await Category.findOneAndUpdate(
                { name: cat.name },
                { $set: { ...cat, isActive: true } },
                { upsert: true, new: true }
            );
        }
        res.json({ message: 'Categories seeded with icons successfully!' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

// Reorder categories
router.patch('/reorder', async (req, res) => {
    try {
        const { categories } = req.body; // Array of { id, order }
        if (!categories || !Array.isArray(categories)) {
            return res.status(400).json({ message: 'Invalid categories data' });
        }

        const bulkOps = categories.map(cat => ({
            updateOne: {
                filter: { _id: cat.id },
                update: { $set: { order: cat.order } }
            }
        }));

        await Category.bulkWrite(bulkOps);
        res.json({ message: 'Categories reordered successfully' });
    } catch (err) {
        res.status(500).json({ message: err.message });
    }
});

module.exports = router;
