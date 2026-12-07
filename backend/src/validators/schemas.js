// Request-body validation rules (zod). The Flutter form validators mirror these.
const { z } = require('zod');

const TYPES = ['movie', 'series', 'anime', 'documentary'];
const MOODS = ['chill', 'funny', 'thrilling', 'emotional', 'mindblowing', 'scary'];
const TITLE_STATUS = ['planned', 'watching', 'completed', 'dropped'];
const PARTY_STATUS = ['upcoming', 'done', 'cancelled'];

// Client-side timestamp of the change. Used for last-write-wins conflict checks.
const clientTimestamp = z.string().datetime({ offset: true });

const titleBody = z
  .object({
    id: z.string().uuid(),
    name: z.string().trim().min(1, 'Name is required').max(120),
    type: z.enum(TYPES),
    genre: z.string().trim().min(1, 'Genre is required').max(40),
    mood: z.enum(MOODS),
    durationMin: z.number().int().positive().max(1000),
    totalEpisodes: z.number().int().min(1).max(5000).default(1),
    watchedEpisodes: z.number().int().min(0).default(0),
    status: z.enum(TITLE_STATUS).default('planned'),
    rating: z.number().int().min(0).max(5).default(0),
    review: z.string().max(1000).default(''),
    updatedAt: clientTimestamp,
  })
  .refine((t) => t.watchedEpisodes <= t.totalEpisodes, {
    message: 'watchedEpisodes cannot exceed totalEpisodes',
    path: ['watchedEpisodes'],
  });

const partyBody = z.object({
  id: z.string().uuid(),
  name: z.string().trim().min(1, 'Name is required').max(100),
  partyDate: z.string().datetime({ offset: true }),
  location: z.string().trim().min(1, 'Location is required').max(120),
  notes: z.string().max(1000).default(''),
  guests: z.array(z.string().trim().min(1).max(50)).max(50).default([]),
  titleIds: z.array(z.string().uuid()).max(30).default([]),
  status: z.enum(PARTY_STATUS).default('upcoming'),
  updatedAt: clientTimestamp,
});

const deleteBody = z.object({ updatedAt: clientTimestamp }).partial();

module.exports = { titleBody, partyBody, deleteBody, TYPES, MOODS, TITLE_STATUS, PARTY_STATUS };
