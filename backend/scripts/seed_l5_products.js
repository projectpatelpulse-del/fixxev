const mongoose = require('mongoose');
const fs = require('fs');
const path = require('path');
// const csv = require('csv-parse/sync'); // Removed unused dependency

require('dotenv').config({ path: path.join(__dirname, '../.env') });

// Models
const NewProduct = require('../models/NewProduct');
const Category = require('../models/Category');

// CSV Path (Hardcoded based on user input, or adjustable)
const CSV_PATH = '/Users/patelpulseventures/Documents/rohit/fixxev new/Fixxev/L5 image fixxev catelog image  (1).csv';

async function seed() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('MongoDB Connected');

        // 1. Ensure Category 'L5' exists
        let l5Category = await Category.findOne({ name: 'L5' });
        if (!l5Category) {
            console.log('Category L5 not found. Creating...');
            l5Category = new Category({
                name: 'L5',
                description: 'L5 Catalog Products',
                isActive: true
            });
            await l5Category.save();
            console.log(`Created Category: ${l5Category.name} (${l5Category._id})`);
        } else {
            console.log(`Found Category: ${l5Category.name} (${l5Category._id})`);
        }

        // 2. Read and Parse CSV
        const fileContent = fs.readFileSync(CSV_PATH, 'utf8');
        // Split by lines
        const lines = fileContent.split(/\r?\n/);

        // Structure:
        // Line 0: "Table 1,,," (Skip)
        // Line 1: "SL.No.,Parts Name,Category,Links" (Header)
        // Line 2+: Data

        let count = 0;
        let skipped = 0;

        // Skip first 2 lines
        for (let i = 2; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;

            // Simple CSV parsing (handling potential quoted commas is hard without lib, but let's try standard split)
            // The file seems to have quoted URLs: "https://..."

            // Regex to match CSV fields respecting quotes
            // Matches: "quoted field" OR non-comma-field
            const matches = line.match(/(".*?"|[^",\s]+)(?=\s*,|\s*$)/g);
            // Actually, simpler approach: split by comma, but handle quotes manually if needed.
            // Given the file format shown:
            // 8,Head Lamp Cover ( Left) ,L5,"https://m.media-amazon.com..."
            // "Head Lamp Cover ( Left) " contains NO commas.
            // So split(',') should work mostly, but URL might contain commas (rare).
            // Let's use a robust regex or manual parse.

            // Using a simple regex splitter for now
            // capturing groups: 1=SL, 2=Name, 3=Category, 4=Link
            // But CSV structure is simple: 4 columns.

            // Helper to parsing line
            const parseLine = (text) => {
                const result = [];
                let current = '';
                let inQuote = false;
                for (let k = 0; k < text.length; k++) {
                    const char = text[k];
                    if (char === '"') {
                        inQuote = !inQuote;
                    } else if (char === ',' && !inQuote) {
                        result.push(current.trim());
                        current = '';
                    } else {
                        current += char;
                    }
                }
                result.push(current.trim());
                return result;
            };

            const cols = parseLine(line);

            // Index 0: SL.No
            // Index 1: Parts Name
            // Index 2: Category (L5)
            // Index 3: Links

            const name = cols[1] ? cols[1].replace(/^"|"$/g, '') : '';
            const categoryCode = cols[2];
            let link = cols[3] ? cols[3].replace(/^"|"$/g, '') : '';

            if (!name) {
                console.log(`Skipping Row ${i + 1}: Missing Name`);
                skipped++;
                continue;
            }

            // Clean Link
            if (link === 'Links') continue; // Header repeat check?

            // Create Product
            // Check if exists to avoid duplicates?
            const existing = await NewProduct.findOne({ name: name, categoryId: l5Category._id });
            if (existing) {
                // Force update image if CSV has one
                if (link && existing.image !== link) {
                    existing.image = link;
                    existing.images = [link]; // Reset gallery to this single image
                    await existing.save();
                    console.log(`Updated Image for: ${name}`);
                } else {
                    console.log(`Skipped (Up to date): ${name}`);
                }
                skipped++;
                continue;
            }

            const newProduct = new NewProduct({
                name: name,
                categoryId: l5Category._id,
                categoryName: l5Category.name,
                price: 0, // Default price as CSV has none
                stock: 100,
                status: 'In Stock',
                image: link,
                images: link ? [link] : [],
                description: 'Imported from L5 Catalog',
                isActive: true
            });

            await newProduct.save();
            console.log(`Added: ${name}`);
            count++;
        }

        console.log(`\nSeeding Complete.`);
        console.log(`Added: ${count}`);
        console.log(`Skipped (Empty/Exist): ${skipped}`);

        process.exit(0);
    } catch (err) {
        console.error('Seeding Failed:', err);
        process.exit(1);
    }
}

seed();
