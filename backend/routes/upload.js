// Sync version 1.1.0 - Cloudflare R2 Storage (Now using ImageKit)
const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const ImageKit = require('imagekit');

// Initialize ImageKit
const imagekit = new ImageKit({
    publicKey: process.env.IMAGEKIT_PUBLIC_KEY,
    privateKey: process.env.IMAGEKIT_API_SECRET,
    urlEndpoint: process.env.IMAGEKIT_URL
});

// Configure Multer for ImageKit (Memory Storage)
const storage = multer.memoryStorage();
const upload = multer({
    storage: storage,
    limits: { fileSize: 50 * 1024 * 1024 } // 50MB limit
});

// Upload Endpoint for ImageKit
router.post('/', upload.single('image'), async (req, res) => {
    if (!req.file) {
        console.error('No file in request');
        return res.status(400).json({ message: 'No file uploaded' });
    }

    try {
        console.log('Uploading file to ImageKit:', req.file.originalname);

        // Upload to ImageKit
        const folderName = "/uploads";
        const response = await imagekit.upload({
            file: req.file.buffer, // Required
            fileName: `${Date.now()}-${req.file.originalname.replace(/\s+/g, '-').toLowerCase()}`, // Required
            folder: folderName
        });

        console.log('File uploaded successfully to ImageKit:', response.url);

        res.status(200).json({
            message: 'Image uploaded successfully!',
            file: {
                name: response.name,
                size: response.size,
                filePath: response.filePath,
                fileType: response.fileType
            },
            url: response.url
        });
    } catch (error) {
        console.error('Error processing upload to ImageKit:', error);
        res.status(500).json({ message: 'Server error processing upload', error: error.message || error });
    }
});

/* PREVIOUS IMAGE UPLOAD CODE (COMMENTED OUT AS REQUESTED)
const { S3Client } = require('@aws-sdk/client-s3');
const multerS3 = require('multer-s3');
const fs = require('fs');

let upload;

// Use R2 if credentials exist
const useR2 = process.env.R2_ACCOUNT_ID &&
    process.env.R2_ACCESS_KEY_ID &&
    process.env.R2_SECRET_ACCESS_KEY &&
    process.env.R2_BUCKET_NAME;

console.log('--- STORAGE DEBUG ---');
console.log('R2_ACCOUNT_ID:', process.env.R2_ACCOUNT_ID ? 'Set' : 'Missing');
console.log('R2_ACCESS_KEY_ID:', process.env.R2_ACCESS_KEY_ID ? 'Set' : 'Missing');
console.log('R2_SECRET_ACCESS_KEY:', process.env.R2_SECRET_ACCESS_KEY ? 'Set' : 'Missing');
console.log('R2_BUCKET_NAME:', process.env.R2_BUCKET_NAME ? 'Set' : 'Missing');
console.log('Storage Engine Selected:', useR2 ? 'Cloudflare R2' : 'Local Storage / Cloudinary');
console.log('---------------------');

if (useR2) {
    console.log('Using Cloudflare R2 Storage');

    const s3 = new S3Client({
        region: 'auto',
        endpoint: `https://${process.env.R2_ACCOUNT_ID}.r2.cloudflarestorage.com`,
        credentials: {
            accessKeyId: process.env.R2_ACCESS_KEY_ID,
            secretAccessKey: process.env.R2_SECRET_ACCESS_KEY,
        },
    });

    const storage = multerS3({
        s3: s3,
        bucket: process.env.R2_BUCKET_NAME,
        contentType: multerS3.AUTO_CONTENT_TYPE,
        // acl: 'public-read', // Removed to avoid R2 ACL issues
        key: function (req, file, cb) {
            const name = path.parse(file.originalname).name.replace(/\s+/g, '-').toLowerCase();
            const uniqueSuffix = Date.now();
            cb(null, `uploads/${uniqueSuffix}-${name}${path.extname(file.originalname)}`);
        }
    });

    upload = multer({ storage: storage });
} else {
    // ... (local storage config remains same)
    console.log('Using Local Storage (R2 credentials missing)');
    const uploadDir = path.join(__dirname, '../uploads');
    if (!fs.existsSync(uploadDir)) {
        fs.mkdirSync(uploadDir, { recursive: true });
    }

    const storage = multer.diskStorage({
        destination: (req, file, cb) => {
            cb(null, uploadDir);
        },
        filename: (req, file, cb) => {
            const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
            cb(null, uniqueSuffix + path.extname(file.originalname));
        }
    });

    upload = multer({
        storage: storage,
        limits: { fileSize: 50 * 1024 * 1024 }, // 50MB limit
        fileFilter: (req, file, cb) => {
            const filetypes = /jpeg|jpg|png|webp|gif|avif|pdf/;
            const mimetype = filetypes.test(file.mimetype);
            const extname = filetypes.test(path.extname(file.originalname).toLowerCase());

            if (mimetype || extname) {
                return cb(null, true);
            }
            cb(new Error("Only image files (jpeg, jpg, png, webp, gif, avif) and PDFs are allowed!"));
        }
    });
}

// Upload endpoint
router.post('/', (req, res) => {
    upload.single('image')(req, res, (err) => {
        if (err instanceof multer.MulterError) {
            console.error('Multer error:', err);
            return res.status(400).json({ message: `Upload error: ${err.message}`, error: err });
        } else if (err) {
            console.error('Unknown Upload error:', err);
            return res.status(400).json({ message: `Server Upload Error: ${err.message}`, error: err.toString() });
        }

        if (!req.file) {
            console.error('No file in request');
            return res.status(400).json({ message: 'No file uploaded' });
        }

        try {
            console.log('File uploaded successfully:', req.file.location || req.file.filename);

            let url;
            if (useR2) {
                // R2 Public URL Construction
                // If using custom domain: https://media.fixxev.in/uploads/filename
                // If using r2.dev: https://pub-xxx.r2.dev/uploads/filename
                const publicDomain = process.env.R2_PUBLIC_DOMAIN || '';
                // multer-s3 returns 'key' in req.file
                url = `${publicDomain}/${req.file.key}`;
            } else {
                const protocol = req.protocol;
                const host = req.get('host');
                url = `${protocol}://${host}/uploads/${req.file.filename}`;
            }

            res.status(200).json({
                message: 'Image uploaded successfully!',
                file: req.file,
                url: url
            });
        } catch (error) {
            console.error('Error processing upload:', error);
            res.status(500).json({ message: 'Server error processing upload' });
        }
    });
});
*/

module.exports = router;
