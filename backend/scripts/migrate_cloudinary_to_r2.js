const mongoose = require('mongoose');
const { S3Client, PutObjectCommand } = require('@aws-sdk/client-s3');
const https = require('https');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

// Models
const Product = require('../models/Product');
const User = require('../models/User');
const Media = require('../models/Media');
const Category = require('../models/Category');
const Service = require('../models/Service');
const TeamMember = require('../models/TeamMember'); // Note: filename Check
const NewProduct = require('../models/NewProduct');
const Blog = require('../models/Blog');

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
                // If 404, maybe image is gone? resolve null
                if (res.statusCode === 404) {
                    console.warn(`⚠️ Warning: Image not found (404): ${url}`);
                    resolve(null);
                    return;
                }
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

async function processSingleUrl(url) {
    // Migrate if it's a valid URL and NOT already on R2
    if (!url || !url.startsWith('http')) return null;
    if (url.includes('.r2.dev') || (process.env.R2_PUBLIC_DOMAIN && url.includes(process.env.R2_PUBLIC_DOMAIN))) return null;

    try {
        console.log(`Migrating URL: ${url}`);
        // Handle filenames from URL
        let filename = path.basename(url.split('?')[0]);
        // Sanitize filename
        filename = filename.replace(/[^a-zA-Z0-9._-]/g, '_');
        if (!filename) filename = 'image';

        const buffer = await downloadImage(url);

        if (!buffer) return null; // Failed download

        // Detect content type
        const ext = path.extname(filename).toLowerCase();
        let contentType = 'image/jpeg'; // default
        if (ext === '.png') contentType = 'image/png';
        if (ext === '.webp') contentType = 'image/webp';
        if (ext === '.gif') contentType = 'image/gif';
        if (ext === '.svg') contentType = 'image/svg+xml';

        const newUrl = await uploadToR2(buffer, filename, contentType);
        console.log(`✅ Uploaded: ${newUrl}`);
        return newUrl;
    } catch (err) {
        console.error(`❌ Error migrating ${url}: ${err.message}`);
        return null;
    }
}

async function migrateCollection(Model, modelName, urlField) {
    console.log(`\n--- Starting migration for ${modelName} (${urlField}) ---`);

    // Find docs that HAVE a value (any string)
    // We filter in code to be safer/simpler than complex regex
    const query = {};
    query[urlField] = { $exists: true, $ne: null };

    const docs = await Model.find(query);
    console.log(`Found ${docs.length} documents to check.`);

    let successCount = 0;
    let errorCount = 0;

    for (const doc of docs) {
        // ... loop logic remains same, relies on processSingleUrl checks

        const value = doc[urlField];
        let modified = false;

        if (Array.isArray(value)) {
            // Handle Array of Strings (e.g., NewProduct.images)
            for (let i = 0; i < value.length; i++) {
                if (typeof value[i] === 'string' && value[i].includes('cloudinary.com')) {
                    const newUrl = await processSingleUrl(value[i]);
                    if (newUrl) {
                        value[i] = newUrl;
                        modified = true;
                    } else {
                        errorCount++;
                    }
                }
            }
            if (modified) {
                // Must mark array as modified if mixed content or not detected auto
                doc.markModified(urlField);
            }
        } else if (typeof value === 'string') {
            // Handle Single String
            const newUrl = await processSingleUrl(value);
            if (newUrl) {
                doc[urlField] = newUrl;
                modified = true;
            } else {
                errorCount++;
            }
        }

        if (modified) {
            try {
                await doc.save();
                successCount++;
            } catch (saveErr) {
                console.error(`Error saving doc ${doc._id}: ${saveErr.message}`);
                errorCount++;
            }
        }
    }

    console.log(`${modelName} migration complete. Updated docs: ${successCount}, Errors (individual images): ${errorCount}`);
}

async function run() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('MongoDB Connected');

        // 1. Initial Models
        await migrateCollection(Product, 'Product', 'image');
        await migrateCollection(Media, 'Media', 'url');
        await migrateCollection(User, 'User', 'profileImage');

        // 2. Additional Models (Fix for "All Images")
        await migrateCollection(Category, 'Category', 'image');
        await migrateCollection(Category, 'Category', 'icon');

        await migrateCollection(Service, 'Service', 'image');

        await migrateCollection(TeamMember, 'TeamMember', 'image');

        await migrateCollection(Blog, 'Blog', 'image');

        // 3. New Products (Has both image AND images array)
        await migrateCollection(NewProduct, 'NewProduct', 'image');
        await migrateCollection(NewProduct, 'NewProduct', 'images'); // Handles Array!

        console.log('\nAll migrations completed successfully!');
        process.exit(0);
    } catch (err) {
        console.error('Migration failed:', err);
        process.exit(1);
    }
}

run();
