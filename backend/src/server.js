require('dotenv').config({ quiet: true });
const app = require('./app');
const { migrate } = require('./db');

const PORT = process.env.PORT || 3000;

migrate()
  .then(() => {
    app.listen(PORT, () => console.log(`ReelCircle API listening on port ${PORT}`));
  })
  .catch((err) => {
    console.error('Failed to start:', err.message);
    process.exit(1);
  });
