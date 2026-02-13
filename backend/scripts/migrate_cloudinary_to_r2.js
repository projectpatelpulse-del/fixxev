const mongoose = require('mongoose');
const { S3Client, PutObjectCommand } = require('@aws-sdk/client-s3');
const https = require('https');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

// Models
const Product = require('../models/Product');
const User = require('../models/User');
const Media = require('../models/Media');

// Config check
const REQUIRED_ENV = [
    'MONGODB_URI',
    'R2_ACCOUNT_ID',
    'R2_ACCESS_KEY_ID',
    'R2_SECRET_ACCESS_KEY',
    'R2_BUCKET_NAME',
    'R2_PUBLIC_DOMAIN'
];

const missing = REQUIRED_ENV.filter(key => !process.env[key]);
if (missing.length > 0) {
    console.error(`Missing required env vars: ${missing.join(', ')}`);
    process.exit(1);
}

// R2 Client
const s3 = new S3Client({
    region: 'auto',
    endpoint: `https://${process.env.R2_ACCOUNT_ID}.r2.cloudflarestorage.com`,
    credentials: {
        accessKeyId: process.env.R2_ACCESS_KEY_ID,
        secretAccessKey: process.env.R2_SECRET_ACCESS_KEY,
    },
});

async function downloadImage(url) {
    return new Promise((resolve, reject) => {
        https.get(url, (res) => {
            if (res.statusCode !== 200) {
                reject(new Error(`Failed to download: Status ${res.statusCode}`));
                return;
            }
            const data = [];
            res.on('data', (chunk) => data.push(chunk));
            res.on('end', () => resolve(Buffer.concat(data)));
        }).on('error', (err) => reject(err));
    });
}

async function uploadToR2(buffer, filename, contentType) {
    const key = `migrated/${Date.now()}-${filename}`;
    await s3.send(new PutObjectCommand({
        Bucket: process.env.R2_BUCKET_NAME,
        Key: key,
        Body: buffer,
        ContentType: contentType
        // ACL: 'public-read' // Removed for R2
    }));
    return `${process.env.R2_PUBLIC_DOMAIN}/${key}`;
}

async function migrateCollection(Model, modelName, urlField) {
    console.log(`\nStarting migration for ${modelName}...`);

    // Find docs with Cloudinary URLs
    const query = {};
    query[urlField] = { $regex: /cloudinary\.com/ };

    const docs = await Model.find(query);
    console.log(`Found ${docs.length} documents to migrate in ${modelName}`);

    let successCount = 0;
    let errorCount = 0;

    for (const doc of docs) {
        const oldUrl = doc[urlField];
        if (!oldUrl) continue;

        try {
            console.log(`Migrating ${doc._id}: ${oldUrl}`);

            // Extract filename from Cloudinary URL
            const filename = path.basename(oldUrl).split('?')[0]; // simple extraction

            // Download
            const buffer = await downloadImage(oldUrl);

            // Detect content type (simple)
            const ext = path.extname(filename).toLowerCase();
            const contentType = ext === '.png' ? 'image/png' :
                ext === '.webp' ? 'image/webp' :
                    ext === '.gif' ? 'image/gif' : 'image/jpeg';

            // Upload to R2
            const newUrl = await uploadToR2(buffer, filename, contentType);

            // Update Doc
            doc[urlField] = newUrl;
            await doc.save();

            console.log(`✅ Success: ${newUrl}`);
            successCount++;
        } catch (err) {
            console.error(`❌ Failed: ${err.message}`);
            errorCount++;
        }
    }

    console.log(`${modelName} migration complete. Success: ${successCount}, Errors: ${errorCount}`);
}

async function run() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('MongoDB Connected');

        // Migrate Products
        await migrateCollection(Product, 'Product', 'image');

        // Migrate Media
        await migrateCollection(Media, 'Media', 'url');

        // Migrate Users
        await migrateCollection(User, 'User', 'profileImage');

        console.log('\nAll migrations completed!');
        process.exit(0);
    } catch (err) {
        console.error('Migration failed:', err);
        process.exit(1);
    }
}

run();
