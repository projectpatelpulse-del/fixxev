const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const InvoiceTemplate = require('../models/InvoiceTemplate');
const Order = require('../models/Order');
const Admin = require('../models/Admin');
const handlebars = require('handlebars');
const puppeteer = require('puppeteer');

// Multer setup for template uploads
const templateDir = path.join(__dirname, '../invoice_templates');
if (!fs.existsSync(templateDir)) {
    fs.mkdirSync(templateDir, { recursive: true });
}

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, templateDir);
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        cb(null, 'asset-' + uniqueSuffix + path.extname(file.originalname));
    }
});

const upload = multer({
    storage: storage,
    fileFilter: (req, file, cb) => {
        const filetypes = /jpeg|jpg|png|webp|pdf/;
        const extname = filetypes.test(path.extname(file.originalname).toLowerCase());
        const mimetype = filetypes.test(file.mimetype);
        if (mimetype || extname) {
            return cb(null, true);
        }
        cb(new Error("Only images and PDFs are allowed!"));
    }
});

// Helper to generate a basic HTML template with the file as background
const generateDefaultHtml = (assetUrl, assetName, fileType) => {
    return `<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <style>
        @page { size: A4; margin: 0; }
        body { margin: 0; padding: 0; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; }
        .page { position: relative; width: 210mm; height: 297mm; overflow: hidden; background: white; }
        .background { position: absolute; top: 0; left: 0; width: 100%; height: 100%; z-index: 1; }
        .background img { width: 100%; height: 100%; object-fit: contain; opacity: 0.9; }
        .content { position: relative; z-index: 2; padding: 25mm 20mm; height: 100%; box-sizing: border-box; }
        .header { display: flex; justify-content: space-between; margin-bottom: 30px; }
        .invoice-title { font-size: 32px; font-weight: bold; color: #437BDC; margin: 0; }
        .details-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 40px; margin-bottom: 40px; }
        .section-title { font-weight: bold; text-transform: uppercase; font-size: 12px; color: #666; margin-bottom: 8px; border-bottom: 1px solid #eee; padding-bottom: 4px; }
        .items-table { width: 100%; border-collapse: collapse; margin: 30px 0; }
        .items-table th { background: #f8f9fa; padding: 12px 10px; text-align: left; font-size: 13px; border-bottom: 2px solid #437BDC; }
        .items-table td { padding: 12px 10px; border-bottom: 1px solid #eee; font-size: 14px; }
        .text-right { text-align: right; }
        .totals { margin-left: auto; width: 250px; }
        .total-row { display: flex; justify-content: space-between; padding: 8px 0; font-size: 14px; }
        .grand-total { border-top: 2px solid #437BDC; margin-top: 10px; padding-top: 10px; font-weight: bold; font-size: 18px; color: #437BDC; }
        .footer { position: absolute; bottom: 20mm; left: 20mm; right: 20mm; font-size: 11px; color: #888; border-top: 1px solid #eee; padding-top: 10px; }
        .bank-details { margin-top: 20px; font-size: 12px; border: 1px dashed #ccc; padding: 10px; border-radius: 4px; }
    </style>
</head>
<body>
    <div class="page">
        <div class="background">
            <img src="${assetUrl}" />
        </div>
        <div class="content">
            <div class="header">
                <div>
                    <h1 class="invoice-title">INVOICE</h1>
                    <p style="margin: 5px 0;">Order #: {{orderId}}</p>
                    <p style="margin: 5px 0;">Date: {{createdAt}}</p>
                </div>
                <div class="text-right">
                   {{#if admin.name}}
                    <h3 style="margin: 0;">{{admin.name}}</h3>
                    <p style="margin: 5px 0; font-size: 12px;">{{admin.address}}</p>
                    <p style="margin: 5px 0; font-size: 12px;">GST: {{admin.accountingDetails.gstNumber}}</p>
                    {{/if}}
                </div>
            </div>

            <div class="details-grid">
                <div>
                    <div class="section-title">Bill To</div>
                    <p style="margin: 0; font-weight: bold;">{{customerName}}</p>
                    <p style="margin: 5px 0; font-size: 13px; color: #444;">{{billingAddress}}</p>
                    <p style="margin: 5px 0; font-size: 13px; color: #444;">{{customerPhone}}</p>
                    {{#if gstNumber}}<p style="margin: 5px 0; font-size: 13px;">GST: {{gstNumber}}</p>{{/if}}
                </div>
                <div>
                    <div class="section-title">Shipping To</div>
                    <p style="margin: 0; font-weight: bold;">{{customerName}}</p>
                    <p style="margin: 5px 0; font-size: 13px; color: #444;">{{shippingAddress}}</p>
                </div>
            </div>

            <table class="items-table">
                <thead>
                    <tr>
                        <th>Item Description</th>
                        <th class="text-right">Price</th>
                        <th class="text-right">Qty</th>
                        <th class="text-right">Total</th>
                    </tr>
                </thead>
                <tbody>
                    {{#each items}}
                    <tr>
                        <td>{{name}}</td>
                        <td class="text-right">₹{{price}}</td>
                        <td class="text-right">{{quantity}}</td>
                        <td class="text-right">₹{{itemTotal}}</td>
                    </tr>
                    {{/each}}
                </tbody>
            </table>

            <div class="totals">
                <div class="total-row">
                    <span>Subtotal:</span>
                    <span>₹{{totalAmount}}</span>
                </div>
                <div class="total-row grand-total">
                    <span>Grand Total:</span>
                    <span>₹{{totalAmount}}</span>
                </div>
            </div>

            {{#if admin.accountingDetails.bankName}}
            <div class="bank-details">
                <div style="font-weight: bold; margin-bottom: 5px;">Bank Details:</div>
                <div>Bank: {{admin.accountingDetails.bankName}}</div>
                <div>A/C: {{admin.accountingDetails.accountNumber}}</div>
                <div>IFSC: {{admin.accountingDetails.ifscCode}}</div>
                <div>Holder: {{admin.accountingDetails.accountHolderName}}</div>
            </div>
            {{/if}}

            <div class="footer">
                <p>This is a computer generated invoice and does not require signature.</p>
                <div style="display: flex; justify-content: space-between; margin-top: 5px;">
                    <span>Thank you for your business!</span>
                    <span>www.fixxev.in</span>
                </div>
            </div>
        </div>
    </div>
</body>
</html>`;
};

// @route   POST /api/invoice-templates/upload
// @desc    Upload an asset and generate an HTML template
router.post('/upload', upload.single('template'), async (req, res) => {
    try {
        if (!req.file) {
            return res.status(400).json({ message: 'Please upload a file' });
        }

        const { name, isDefault } = req.body;
        const filename = req.file.filename;
        
        // Construct the URL to access the asset
        const protocol = req.protocol;
        const host = req.get('host');
        // We serve the invoice_templates folder as static later
        const assetUrl = `${protocol}://${host}/invoice-templates/${filename}`;

        // Create the HTML content
        const htmlContent = generateDefaultHtml(assetUrl, filename, req.file.mimetype);
        
        // Save the HTML file
        const htmlFilename = `template-${Date.now()}.html`;
        const htmlPath = path.join(templateDir, htmlFilename);
        fs.writeFileSync(htmlPath, htmlContent);

        // If this is set as default, unset others
        if (isDefault === 'true') {
            await InvoiceTemplate.updateMany({}, { isDefault: false });
        }

        const newTemplate = new InvoiceTemplate({
            name: name || 'Untitled Template',
            fileUrl: assetUrl,
            fileType: req.file.mimetype.includes('pdf') ? 'pdf' : 'image',
            isDefault: isDefault === 'true',
            htmlContent: htmlFilename // We store the filename of the HTML
        });

        await newTemplate.save();

        res.status(201).json({
            message: 'Template created successfully',
            template: newTemplate
        });
    } catch (error) {
        console.error('Template upload error:', error);
        res.status(500).json({ message: error.message });
    }
});

// @route   GET /api/invoice-templates
// @desc    Get all templates
router.get('/', async (req, res) => {
    try {
        const templates = await InvoiceTemplate.find().sort({ createdAt: -1 });
        res.json(templates);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
});

// @route   DELETE /api/invoice-templates/:id
// @desc    Delete a template
router.delete('/:id', async (req, res) => {
    try {
        const template = await InvoiceTemplate.findById(req.params.id);
        if (!template) {
            return res.status(404).json({ message: 'Template not found' });
        }

        // Delete files
        const assetFilename = template.fileUrl.split('/').pop();
        const assetPath = path.join(templateDir, assetFilename);
        if (fs.existsSync(assetPath)) fs.unlinkSync(assetPath);

        const htmlPath = path.join(templateDir, template.htmlContent);
        if (fs.existsSync(htmlPath)) fs.unlinkSync(htmlPath);

        await template.deleteOne();
        res.json({ message: 'Template deleted' });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
});

// @route   GET /api/invoice-templates/generate/:orderId
// @desc    Generate PDF for an order
router.get('/generate/:orderId', async (req, res) => {
    try {
        const { templateId } = req.query;
        let template;

        if (templateId) {
            template = await InvoiceTemplate.findById(templateId);
        } else {
            template = await InvoiceTemplate.findOne({ isDefault: true });
            if (!template) {
                template = await InvoiceTemplate.findOne().sort({ createdAt: -1 });
            }
        }

        if (!template) {
            return res.status(404).json({ message: 'No invoice template found' });
        }

        const order = await Order.findOne({ orderId: req.params.orderId });
        if (!order) {
            return res.status(404).json({ message: 'Order not found' });
        }

        // Get admin details for the invoice
        const admin = await Admin.findOne({ role: 'super_admin' });

        // Load HTML template
        const htmlPath = path.join(templateDir, template.htmlContent);
        if (!fs.existsSync(htmlPath)) {
            return res.status(404).json({ message: 'HTML template file missing' });
        }

        const source = fs.readFileSync(htmlPath, 'utf8');
        const hTemplate = handlebars.compile(source);

        // Prepare data for Handlebars
        const data = order.toObject();
        data.createdAt = new Date(data.createdAt).toLocaleDateString('en-IN');
        data.items = data.items.map(item => ({
            ...item,
            itemTotal: (item.price * item.quantity).toFixed(2)
        }));
        data.admin = admin ? admin.toObject() : {};

        const html = hTemplate(data);

        // Use Puppeteer to generate PDF
        const browser = await puppeteer.launch({
            args: ['--no-sandbox', '--disable-setuid-sandbox'],
            headless: 'new'
        });
        const page = await browser.newPage();
        
        // We need to wait for the image to load
        await page.setContent(html, { waitUntil: 'networkidle0' });
        
        const pdf = await page.pdf({
            format: 'A4',
            printBackground: true,
            margin: { top: 0, right: 0, bottom: 0, left: 0 }
        });

        await browser.close();

        res.contentType('application/pdf');
        res.setHeader('Content-Disposition', `attachment; filename=Invoice-${order.orderId}.pdf`);
        res.send(pdf);

    } catch (error) {
        console.error('PDF Generation error:', error);
        res.status(500).json({ message: error.message });
    }
});

module.exports = router;
