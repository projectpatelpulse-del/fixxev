const mongoose = require('mongoose');

const invoiceTemplateSchema = new mongoose.Schema({
  name: { type: String, required: true },
  fileUrl: { type: String, required: true }, // The original uploaded file (image/pdf)
  fileType: { type: String, enum: ['image', 'pdf', 'html'], required: true },
  isDefault: { type: Boolean, default: false },
  htmlContent: { type: String }, // Optional: store the HTML structure if needed
  createdAt: { type: Date, default: Date.now }
});

module.exports = mongoose.model('InvoiceTemplate', invoiceTemplateSchema);
