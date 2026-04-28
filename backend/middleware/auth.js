const jwt = require('jsonwebtoken');
const Admin = require('../models/Admin');

const auth = async (req, res, next) => {
    try {
        const token = req.header('Authorization').replace('Bearer ', '');
        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'fixxev_secret');
        const admin = await Admin.findOne({ _id: decoded._id });
        if (!admin) throw new Error();
        req.admin = admin;
        req.role = admin.role;
        req.warehouseId = admin.warehouseId;
        req.storeId = admin.storeId;
        next();
    } catch (e) {
        res.status(401).send({ error: 'Please authenticate.' });
    }
};

module.exports = auth;
