const express = require('express');
const router = express.Router();
const NewProduct = require('../models/NewProduct');

// Get all new products
router.get('/', async (req, res) => {
    try {
        const { categoryId, search } = req.query;
        let query = { isActive: true };
        if (categoryId) {
            query.categoryId = categoryId;
        }
        if (search) {
            query.name = { $regex: search, $options: 'i' };
        }
        const products = await NewProduct.find(query).sort({ createdAt: -1 });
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

module.exports = router;
