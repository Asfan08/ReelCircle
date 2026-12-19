// Integration tests for the REST API (node:test + supertest + a real PostgreSQL).
// Run with: npm test   (needs DATABASE_URL pointing at a throwaway database)
process.env.NODE_ENV = 'test';

const testEnv = require('dotenv').config({
  path: '.env.test',
  override: true,
  quiet: true,
});

if (testEnv.error || !testEnv.parsed?.DATABASE_URL) {
  throw new Error(
    'Testing database is not configured. Create a .env.test file.'
  );
}

const testHost = new URL(testEnv.parsed.DATABASE_URL).hostname;

if (testHost !== 'ep-falling-frost-be6nm83x-pooler.c-9.us-east-2.aws.neon.tech') {
  throw new Error('Tests must use the isolated testing database.');
}

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const request = require('supertest');
const app = require('../src/app');
const { pool, migrate } = require('../src/db');

const DEVICE = 'test-device-' + crypto.randomUUID().slice(0, 8);
const OTHER = 'other-device-' + crypto.randomUUID().slice(0, 8);
const api = (method, url, device = DEVICE) => request(app)[method](url).set('X-Device-Id', device);

const sampleTitle = (over = {}) => ({
  id: crypto.randomUUID(),
  name: 'Interstellar',
  type: 'movie',
  genre: 'Sci-Fi',
  mood: 'mindblowing',
  durationMin: 169,
  totalEpisodes: 1,
  watchedEpisodes: 0,
  status: 'planned',
  rating: 0,
  review: '',
  updatedAt: new Date().toISOString(),
  ...over,
});

before(async () => {
  await migrate();
});

after(async () => {
  await pool.query('DELETE FROM titles WHERE device_id IN ($1,$2)', [DEVICE, OTHER]);
  await pool.query('DELETE FROM watch_parties WHERE device_id IN ($1,$2)', [DEVICE, OTHER]);
  await pool.end();
});

test('health check responds without a device id', async () => {
  const res = await request(app).get('/api/health');
  assert.equal(res.status, 200);
  assert.equal(res.body.status, 'ok');
});

test('requests without X-Device-Id are rejected', async () => {
  const res = await request(app).get('/api/titles');
  assert.equal(res.status, 401);
});

test('full CRUD lifecycle for a title', async () => {
  const t = sampleTitle();
  const created = await api('post', '/api/titles').send(t);
  assert.equal(created.status, 201);
  assert.equal(created.body.name, 'Interstellar');

  const one = await api('get', `/api/titles/${t.id}`);
  assert.equal(one.status, 200);
  assert.equal(one.body.durationMin, 169);

  const updated = await api('put', `/api/titles/${t.id}`).send({
    ...t, status: 'completed', watchedEpisodes: 1, rating: 5, review: 'Amazing',
    updatedAt: new Date(Date.now() + 1000).toISOString(),
  });
  assert.equal(updated.status, 200);
  assert.equal(updated.body.rating, 5);

  const del = await api('delete', `/api/titles/${t.id}`);
  assert.equal(del.status, 204);
  const gone = await api('get', `/api/titles/${t.id}`);
  assert.equal(gone.status, 404);
});

test('validation errors return 400 with field details', async () => {
  const res = await api('post', '/api/titles').send(sampleTitle({ name: '', rating: 9 }));
  assert.equal(res.status, 400);
  const fields = res.body.details.map((d) => d.field);
  assert.ok(fields.includes('name'));
  assert.ok(fields.includes('rating'));
});

test('watched episodes cannot exceed total episodes', async () => {
  const res = await api('post', '/api/titles').send(sampleTitle({ totalEpisodes: 3, watchedEpisodes: 5 }));
  assert.equal(res.status, 400);
});

test('repeated POST with the same id is idempotent', async () => {
  const t = sampleTitle();
  assert.equal((await api('post', '/api/titles').send(t)).status, 201);
  const again = await api('post', '/api/titles').send(t);
  assert.equal(again.status, 200);
  const list = await api('get', '/api/titles?q=Interstellar');
  assert.equal(list.body.items.filter((i) => i.id === t.id).length, 1);
});

test('PUT for an unknown id upserts (offline-created record)', async () => {
  const t = sampleTitle({ name: 'Created offline' });
  const res = await api('put', `/api/titles/${t.id}`).send(t);
  assert.equal(res.status, 201);
});

test('older edit is rejected with 409 and the server copy', async () => {
  const t = sampleTitle({ name: 'Conflict test' });
  await api('post', '/api/titles').send(t);
  const newer = new Date(Date.now() + 60_000).toISOString();
  await api('put', `/api/titles/${t.id}`).send({ ...t, rating: 4, updatedAt: newer });

  const stale = await api('put', `/api/titles/${t.id}`).send({ ...t, rating: 1, updatedAt: t.updatedAt });
  assert.equal(stale.status, 409);
  assert.equal(stale.body.server.rating, 4);
});

test('delta sync returns only changes since the cursor, including deletions', async () => {
  const first = await api('get', '/api/titles?since=1970-01-01T00:00:00Z');
  const cursor = first.body.serverTime;

  const t = sampleTitle({ name: 'Delta item' });
  await api('post', '/api/titles').send(t);
  await api('delete', `/api/titles/${t.id}`);

  const delta = await api('get', `/api/titles?since=${encodeURIComponent(cursor)}`);
  assert.equal(delta.status, 200);
  const item = delta.body.items.find((i) => i.id === t.id);
  assert.ok(item, 'changed item is in the delta');
  assert.equal(item.deleted, true);
});

test('devices cannot see each other\'s data', async () => {
  const t = sampleTitle({ name: 'Private' });
  await api('post', '/api/titles').send(t);
  const res = await api('get', `/api/titles/${t.id}`, OTHER);
  assert.equal(res.status, 404);
  const clash = await api('post', '/api/titles', OTHER).send(t);
  assert.equal(clash.status, 409);
});

test('watch party CRUD with guests and linked titles', async () => {
  const titleId = crypto.randomUUID();
  await api('post', '/api/titles').send(sampleTitle({ id: titleId }));
  const p = {
    id: crypto.randomUUID(),
    name: 'Friday Movie Night',
    partyDate: new Date(Date.now() + 86_400_000).toISOString(),
    location: 'Nimal\'s place',
    notes: 'Bring snacks',
    guests: ['Nimal', 'Sara'],
    titleIds: [titleId],
    status: 'upcoming',
    updatedAt: new Date().toISOString(),
  };
  const created = await api('post', '/api/parties').send(p);
  assert.equal(created.status, 201);
  assert.deepEqual(created.body.guests, ['Nimal', 'Sara']);

  const updated = await api('put', `/api/parties/${p.id}`).send({
    ...p, guests: ['Nimal', 'Sara', 'Kamal'], updatedAt: new Date(Date.now() + 1000).toISOString(),
  });
  assert.equal(updated.body.guests.length, 3);

  const stats = await api('get', '/api/stats');
  assert.equal(stats.status, 200);
  assert.ok(stats.body.upcomingParties >= 1);

  assert.equal((await api('delete', `/api/parties/${p.id}`)).status, 204);
});

test('malformed ids and unknown routes are handled', async () => {
  assert.equal((await api('get', '/api/titles/not-a-uuid')).status, 400);
  assert.equal((await api('get', '/api/nope')).status, 404);
});
