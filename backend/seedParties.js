require('dotenv').config();
const mongoose = require('mongoose');
const Party = require('./models/Party');

async function seedParty() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to MongoDB');

        const existing = await Party.findOne({ name: 'Arbaj khan' });
        if (existing) {
            console.log('Party already exists');
        } else {
            const party = new Party({
                name: 'Arbaj khan',
                designation: 'Managing Director',
                gstin: '09AAQCP3235R1ZJ',
                phone: '8977909090',
                email: 'arbaj@gmail.com',
                gstType: 'Registered-Regular',
                state: 'Haryana',
                billingAddress: 'gurugram',
                openingBalance: 0,
                balanceType: 'To Receive'
            });
            await party.save();
            console.log('Sample party seeded!');
        }

        process.exit(0);
    } catch (err) {
        console.error(err);
        process.exit(1);
    }
}

seedParty();
