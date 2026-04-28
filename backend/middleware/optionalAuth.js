const jwt = require('jsonwebtoken');
const Admin = require('../models/Admin');

const optionalAuth = async (req, res, next) => {
    try {
        const authHeader = req.header('Authorization');
        if (!authHeader) {
            return next();
        }

        const token = authHeader.replace('Bearer ', '');
        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'fixxev_secret');
        const admin = await Admin.findOne({ _id: decoded._id });

        if (admin) {
            req.admin = admin;
            req.role = admin.role;
            req.warehouseId = admin.warehouseId;
            req.storeId = admin.storeId;
        }
        next();
    } catch (e) {
        // Just continue as non-auth if token is invalid
        next();
    }
};

module.exports = optionalAuth;
