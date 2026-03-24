const mongoose = require('mongoose');
const Order = require('./models/Order');

async function checkOrders() {
    try {
        await mongoose.connect('mongodb+srv://yogeshppv123_fixxev:Fixxev678@fixxev.xz5carl.mongodb.net/?appName=Fixxev'); // Assuming default local mongo or look for env
        console.log('Connected to MongoDB');
        
        const count = await Order.countDocuments({});
        console.log(`Total orders: ${count}`);
        
        const ordersWithParty = await Order.countDocuments({ partyId: { $exists: true, $ne: null } });
        console.log(`Orders with partyId: ${ordersWithParty}`);
        
        const sampleOrders = await Order.find({}).limit(5).lean();
        console.log('Sample Orders:', JSON.stringify(sampleOrders, null, 2));
        
        process.exit(0);
    } catch (err) {
        console.error(err);
        process.exit(1);
    }
}

checkOrders();
