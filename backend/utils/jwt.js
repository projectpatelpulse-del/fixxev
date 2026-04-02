const jwt = require('jsonwebtoken');

const ADMIN_JWT_SECRET = process.env.JWT_SECRET || 'fixxev_secret_key_2025';
const LEGACY_ADMIN_JWT_SECRET = 'fixxev_secret';

function signAdminToken(payload) {
    return jwt.sign(payload, ADMIN_JWT_SECRET);
}

function verifyAdminToken(token) {
    try {
        return jwt.verify(token, ADMIN_JWT_SECRET);
    } catch (err) {
        if (LEGACY_ADMIN_JWT_SECRET && LEGACY_ADMIN_JWT_SECRET !== ADMIN_JWT_SECRET) {
            return jwt.verify(token, LEGACY_ADMIN_JWT_SECRET);
        }

        throw err;
    }
}

module.exports = {
    ADMIN_JWT_SECRET,
    signAdminToken,
    verifyAdminToken,
};
