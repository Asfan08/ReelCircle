// Data-access layer. The only place that writes SQL.
// One repository is created per table from a field map
// (camelCase API field -> snake_case column), so titles and watch parties
// share the same sync-aware CRUD logic.
const { pool } = require('../db');

function createRepository({ table, fields, jsonFields = [] }) {
  const apiFields = Object.keys(fields); // e.g. ['name', 'type', ...] (excludes id/device/timestamps)

  // Turns a database row into the JSON shape the app expects.
  function toApi(row) {
    if (!row) return null;
    const out = { id: row.id };
    for (const f of apiFields) out[f] = row[fields[f]];
    out.createdAt = row.created_at.toISOString();
    out.updatedAt = row.updated_at.toISOString();
    out.serverUpdatedAt = row.server_updated_at.toISOString();
    out.deleted = row.deleted;
    return out;
  }

  // Values in column order. JSONB columns need to be stringified for pg.
  function values(data) {
    return apiFields.map((f) => (jsonFields.includes(f) ? JSON.stringify(data[f]) : data[f]));
  }

  return {
    toApi,

    /** List rows for a device. `since` = delta sync (includes soft-deleted rows). */
    async list(deviceId, { since, q, status } = {}) {
      const where = ['device_id = $1'];
      const params = [deviceId];
      if (since) {
        params.push(since);
        where.push(`server_updated_at > $${params.length}`);
      } else {
        where.push('deleted = FALSE');
      }
      if (q) {
        params.push(`%${q}%`);
        where.push(`name ILIKE $${params.length}`);
      }
      if (status) {
        params.push(status);
        where.push(`status = $${params.length}`);
      }
      const { rows } = await pool.query(
        `SELECT * FROM ${table} WHERE ${where.join(' AND ')} ORDER BY server_updated_at ASC`,
        params,
      );
      return rows.map(toApi);
    },

    async findById(deviceId, id) {
      const { rows } = await pool.query(`SELECT * FROM ${table} WHERE id = $1 AND device_id = $2`, [id, deviceId]);
      return rows[0] ? toApi(rows[0]) : null;
    },

    /** Returns the row with this id regardless of device (to detect id clashes). */
    async ownerOf(id) {
      const { rows } = await pool.query(`SELECT device_id FROM ${table} WHERE id = $1`, [id]);
      return rows[0] ? rows[0].device_id : null;
    },

    async insert(deviceId, data) {
      const cols = apiFields.map((f) => fields[f]);
      const placeholders = cols.map((_, i) => `$${i + 4}`);
      const { rows } = await pool.query(
        `INSERT INTO ${table} (id, device_id, updated_at, ${cols.join(', ')})
         VALUES ($1, $2, $3, ${placeholders.join(', ')})
         RETURNING *`,
        [data.id, deviceId, data.updatedAt, ...values(data)],
      );
      return toApi(rows[0]);
    },

    async update(deviceId, data) {
      const sets = apiFields.map((f, i) => `${fields[f]} = $${i + 4}`);
      const { rows } = await pool.query(
        `UPDATE ${table}
            SET ${sets.join(', ')}, updated_at = $3, server_updated_at = NOW(), deleted = FALSE
          WHERE id = $1 AND device_id = $2
          RETURNING *`,
        [data.id, deviceId, data.updatedAt, ...values(data)],
      );
      return toApi(rows[0]);
    },

    /** Soft delete so other copies of the app learn about it during sync. */
    async softDelete(deviceId, id, updatedAt) {
      const { rows } = await pool.query(
        `UPDATE ${table}
            SET deleted = TRUE, updated_at = COALESCE($3, NOW()), server_updated_at = NOW()
          WHERE id = $1 AND device_id = $2
          RETURNING *`,
        [id, deviceId, updatedAt || null],
      );
      return rows[0] ? toApi(rows[0]) : null;
    },
  };
}

module.exports = { createRepository };
