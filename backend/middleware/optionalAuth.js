const Admin = require('../models/Admin');
const { verifyAdminToken } = require('../utils/jwt');

const optionalAuth = async (req, res, next) => {
    try {
        const authHeader = req.header('Authorization');
        if (!authHeader) {
            return next();
        }

        const token = authHeader.replace('Bearer ', '');
        const decoded = verifyAdminToken(token);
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
