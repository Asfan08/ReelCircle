// GET /api/stats - summary numbers for the dashboard (online mode).
const express = require('express');
const { pool } = require('../db');
const { asyncHandler } = require('../middleware/errorHandler');

const router = express.Router();

router.get(
  '/',
  asyncHandler(async (req, res) => {
    const { rows } = await pool.query(
      `SELECT
         COUNT(*)::int                                            AS "totalTitles",
         COUNT(*) FILTER (WHERE status = 'completed')::int        AS "completed",
         COUNT(*) FILTER (WHERE status = 'watching')::int         AS "watching",
         COALESCE(SUM(watched_episodes * duration_min), 0)::int   AS "minutesWatched",
         COALESCE(ROUND(AVG(NULLIF(rating, 0))::numeric, 1), 0)::float AS "averageRating"
       FROM titles WHERE device_id = $1 AND deleted = FALSE`,
      [req.deviceId],
    );
    const parties = await pool.query(
      `SELECT COUNT(*)::int AS "upcomingParties" FROM watch_parties
        WHERE device_id = $1 AND deleted = FALSE AND status = 'upcoming' AND party_date >= NOW()`,
      [req.deviceId],
    );
    res.json({ ...rows[0], ...parties.rows[0] });
  }),
);

module.exports = router;
