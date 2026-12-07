// Express application: middleware and routes (no server start here, so tests can import it).
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const { titleRepository, partyRepository } = require('./repositories');
const { titleBody, partyBody } = require('./validators/schemas');
const { createCrudController } = require('./controllers/crudController');
const { resourceRouter } = require('./routes/resourceRouter');
const statsRouter = require('./routes/statsRouter');
const { requireDeviceId } = require('./middleware/deviceId');
const { notFound, errorHandler } = require('./middleware/errorHandler');

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '100kb' }));
if (process.env.NODE_ENV !== 'test') app.use(morgan('dev'));

// Public health check: the app pings this to decide whether it is online.
app.get('/api/health', (req, res) => res.json({ status: 'ok', time: new Date().toISOString() }));

const titles = createCrudController({ repo: titleRepository, schema: titleBody, label: 'Title' });
const parties = createCrudController({ repo: partyRepository, schema: partyBody, label: 'Watch party' });

app.use('/api/titles', requireDeviceId, resourceRouter(titles));
app.use('/api/parties', requireDeviceId, resourceRouter(parties));
app.use('/api/stats', requireDeviceId, statsRouter);

app.use(notFound);
app.use(errorHandler);

module.exports = app;
