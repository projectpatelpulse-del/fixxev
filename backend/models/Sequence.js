const mongoose = require('mongoose');

const SequenceSchema = new mongoose.Schema({
    id: { type: String, required: true, unique: true }, // e.g. "sales-invoice-2526"
    seq: { type: Number, default: 0 }
});

module.exports = mongoose.model('Sequence', SequenceSchema);
