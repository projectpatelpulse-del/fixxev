const Sequence = require('../models/Sequence');

/**
 * Get next sequence number for a given prefix.
 * e.g. "FIXX/2526/"
 */
const getNextSequence = async (prefix) => {
    const sequence = await Sequence.findOneAndUpdate(
        { id: prefix },
        { $inc: { seq: 1 } },
        { new: true, upsert: true }
    );
    return sequence.seq;
};

const peekNextSequence = async (prefix) => {
    const sequence = await Sequence.findOne({ id: prefix });
    return (sequence ? sequence.seq : 0) + 1;
};

module.exports = { getNextSequence, peekNextSequence };
