const mongoose = require('mongoose');
require('dotenv').config();

const sequenceSchema = new mongoose.Schema({
    id: String,
    seq: { type: Number, default: 0 }
});
const Sequence = mongoose.models.Sequence || mongoose.model('Sequence', sequenceSchema);

async function reset() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to DB');
        
        // Delete local sequence keys for Delivery Challan
        const result = await Sequence.deleteMany({ id: { $regex: 'Delivery Challan-invoice-' } });
        console.log('Sequence for Delivery Challan reset to 0. Number of year-keys deleted:', result.deletedCount);
        
        // Optionally suggest user to delete old test records if they want CH-001
        
        process.exit(0);
    } catch (e) {
        console.error(e);
        process.exit(1);
    }
}

reset();
