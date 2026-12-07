// Every app install generates a random device ID and sends it in the
// X-Device-Id header. Data is scoped to that ID, so no login screen is needed.
const { HttpError } = require('./errorHandler');

const VALID = /^[A-Za-z0-9-]{8,64}$/;

function requireDeviceId(req, res, next) {
  const id = req.get('X-Device-Id');
  if (!id || !VALID.test(id)) {
    return next(new HttpError(401, 'Missing or invalid X-Device-Id header'));
  }
  req.deviceId = id;
  next();
}

module.exports = { requireDeviceId };
