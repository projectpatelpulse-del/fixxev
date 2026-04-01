const express = require('express');
const router = express.Router();
const Purchase = require('../models/Purchase');
const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');
const Inventory = require('../models/Inventory');
const StockMovement = require('../models/StockMovement');
const auth = require('../middleware/auth');

// Create a new purchase and update product stock
router.post('/', auth, async (req, res) => {
    console.log("DEBUG: Received Purchase Body:", req.body);
    try {
        let { supplierName, companyName, gstNumber, invoiceNumber, items, totalAmount, paymentStatus, notes, warehouseId, storeId } = req.body;

        // Automatically assign warehouse/store if not provided and user has a role-specific ID
        if (!warehouseId && req.role === 'warehouse_admin') warehouseId = req.warehouseId;
        if (!storeId && req.role === 'franchise_admin') storeId = req.storeId;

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
                    tax: item.tax || 0,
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

                // 2b. Update warehouse-specific inventory if applicable
                if (warehouseId) {
                    let inventory = await Inventory.findOne({ productId, warehouseId: warehouseId });
                    if (!inventory) {
                        inventory = new Inventory({
                            productId,
                            warehouseId: warehouseId,
                            quantity: Number(item.quantity)
                        });
                    } else {
                        inventory.quantity += Number(item.quantity);
                    }
                    await inventory.save();

                    // Log movement
                    const movement = new StockMovement({
                        productId,
                        toWarehouseId: warehouseId,
                        type: 'Purchase',
                        quantity: Number(item.quantity),
                        notes: `Automatically created from Purchase: ${invoiceNumber || 'N/A'}`,
                        performedBy: req.admin._id
                    });
                    await movement.save();
                }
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
            invoiceNumber,
            items: purchaseItems,
            totalAmount,
            paymentStatus,
            notes,
            warehouseId,
            storeId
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
        let query = {};

        // Filter by warehouse or store based on role
        if (req.role === 'warehouse_admin' && req.warehouseId) {
            query.warehouseId = req.warehouseId;
        } else if (req.role === 'franchise_admin' && req.storeId) {
            query.storeId = req.storeId;
        }

        const purchases = await Purchase.find(query)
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
