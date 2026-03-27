const mongoose = require('mongoose');
require('dotenv').config();
const CRMInvoice = require('./models/CRMInvoice');

async function check() {
    await mongoose.connect(process.env.MONGODB_URI);
    const invoices = await CRMInvoice.find({});
    console.log('Total CRM Invoices:', invoices.length);
    invoices.forEach(inv => {
        console.log(`- ID: ${inv.invoiceId}, Type: ${inv.type}, Client: ${inv.clientName}`);
    });
    process.exit(0);
}

check();
