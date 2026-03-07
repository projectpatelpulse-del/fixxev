const express = require('express');
const router = express.Router();
const Purchase = require('../models/Purchase');
const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');
const auth = require('../middleware/auth');

// Create a new purchase and update product stock
router.post('/', auth, async (req, res) => {
    try {
        const { supplierName, companyName, gstNumber, items, totalAmount, paymentStatus, notes } = req.body;

        const purchaseItems = [];

        // 1. Handle items (both existing and new)
        for (const item of items) {
            let productId = item.productId;
            let productName = item.name;

            // Check if this is a brand new product
            if (item.isNew || !productId) {
                let categoryId = item.categoryId;
                let categoryName = item.categoryName || 'General';

                // Handle on-the-fly category creation
                if (item.isNewCategory && item.newCategoryName) {
                    let category = await Category.findOne({ name: item.newCategoryName });
                    if (!category) {
                        category = new Category({ name: item.newCategoryName });
                        await category.save();
                    }
                    categoryId = category._id;
                    categoryName = category.name;
                }

                const newProduct = new NewProduct({
                    name: item.name,
                    categoryId: categoryId || null,
                    categoryName: categoryName,
                    price: item.price || item.unitCost, // Selling price
                    mrp: item.mrp || item.unitCost * 1.5,
                    stock: 0, // Initial stock 0, will be updated below
                    status: 'In Stock',
                    description: item.description || 'Auto-created from purchase',
                });
                const savedNewProduct = await newProduct.save();
                productId = savedNewProduct._id;
            }

            // 2. Update stock in inventory (NewProduct model)
            const product = await NewProduct.findById(productId);
            if (product) {
                const currentStock = Number(product.stock) || 0;
                const newStock = currentStock + Number(item.quantity);

                let status = 'In Stock';
                if (newStock <= 0) status = 'Out of Stock';
                else if (newStock < 30) status = 'Low Stock';

                await NewProduct.findByIdAndUpdate(productId, {
                    stock: newStock,
                    status: status
                });
            }

            purchaseItems.push({
                productId: productId,
                name: productName,
                quantity: item.quantity,
                unitCost: item.unitCost,
                totalCost: item.totalCost
            });
        }

        // 3. Create the purchase record
        const purchase = new Purchase({
            supplierName,
            companyName,
            gstNumber,
            items: purchaseItems,
            totalAmount,
            paymentStatus,
            notes
        });

        const savedPurchase = await purchase.save();

        res.status(201).json({
            message: 'Purchase recorded and inventory updated successfully',
            purchase: savedPurchase
        });
    } catch (err) {
        console.error('Purchase Error:', err);
        res.status(400).json({ error: err.message });
    }
});

// Get purchase history
router.get('/', auth, async (req, res) => {
    try {
        const purchases = await Purchase.find()
            .populate('items.productId', 'name image SKU')
            .sort({ purchaseDate: -1 });
        res.json(purchases);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
// Save Invoice Details
router.put('/:id/invoice-details', auth, async (req, res) => {
    try {
        const purchase = await Purchase.findById(req.params.id);
        if (!purchase) return res.status(404).json({ message: 'Purchase not found' });

        const { invoiceType, details } = req.body;
        if (!purchase.invoiceDetails) {
            purchase.invoiceDetails = new Map();
        }
        purchase.invoiceDetails.set(invoiceType, details);
        await purchase.save();

        res.json(purchase);
    } catch (err) {
        res.status(400).json({ message: err.message });
    }
});

module.exports = router;
