// Script to drop the stale 'uid_1' index from the users collection
require('dotenv').config();
const mongoose = require('mongoose');

async function fixIndex() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to MongoDB');

        const db = mongoose.connection.db;
        const collection = db.collection('users');

        // List all indexes
        const indexes = await collection.indexes();
        console.log('Current indexes on users collection:');
        indexes.forEach(idx => {
            console.log(`  - ${idx.name}: ${JSON.stringify(idx.key)}`);
        });

        // Check if uid_1 index exists
        const uidIndex = indexes.find(idx => idx.name === 'uid_1');
        if (uidIndex) {
            console.log('\nDropping stale "uid_1" index...');
            await collection.dropIndex('uid_1');
            console.log('✅ Successfully dropped "uid_1" index!');
        } else {
            console.log('\nNo "uid_1" index found. Checking for other uid-related indexes...');
            const uidRelated = indexes.filter(idx =>
                Object.keys(idx.key).some(k => k.toLowerCase().includes('uid'))
            );
            if (uidRelated.length > 0) {
                for (const idx of uidRelated) {
                    console.log(`Dropping index: ${idx.name}`);
                    await collection.dropIndex(idx.name);
                    console.log(`✅ Dropped "${idx.name}"`);
                }
            } else {
                console.log('No uid-related indexes found. The issue may already be fixed.');
            }
        }

        // Verify final indexes
        const finalIndexes = await collection.indexes();
        console.log('\nFinal indexes on users collection:');
        finalIndexes.forEach(idx => {
            console.log(`  - ${idx.name}: ${JSON.stringify(idx.key)}`);
        });

        await mongoose.disconnect();
        console.log('\nDone! You can now register users with different emails.');
        process.exit(0);
    } catch (err) {
        console.error('Error:', err.message);
        process.exit(1);
    }
}

fixIndex();
