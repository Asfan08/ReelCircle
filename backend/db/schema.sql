-- ReelCircle database schema (PostgreSQL)
-- Every row belongs to a device (X-Device-Id header), so each installed app
-- sees only its own data without needing a login screen.
-- Rows are soft-deleted (deleted = TRUE) so offline clients can learn about
-- deletions during delta sync.
-- updated_at        = client time of the edit, used for last-write-wins conflicts.
-- server_updated_at = server time of storage, used as the ?since= sync cursor.

CREATE TABLE IF NOT EXISTS titles (
  id               UUID PRIMARY KEY,
  device_id        VARCHAR(64)  NOT NULL,
  name             VARCHAR(120) NOT NULL,
  type             VARCHAR(20)  NOT NULL CHECK (type IN ('movie','series','anime','documentary')),
  genre            VARCHAR(40)  NOT NULL,
  mood             VARCHAR(20)  NOT NULL CHECK (mood IN ('chill','funny','thrilling','emotional','mindblowing','scary')),
  duration_min     INTEGER      NOT NULL CHECK (duration_min > 0),
  total_episodes   INTEGER      NOT NULL DEFAULT 1 CHECK (total_episodes >= 1),
  watched_episodes INTEGER      NOT NULL DEFAULT 0 CHECK (watched_episodes >= 0),
  status           VARCHAR(20)  NOT NULL DEFAULT 'planned' CHECK (status IN ('planned','watching','completed','dropped')),
  rating           SMALLINT     NOT NULL DEFAULT 0 CHECK (rating BETWEEN 0 AND 5),
  review           TEXT         NOT NULL DEFAULT '',
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),  -- when the user made the change (client clock)
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),  -- when the server stored it (delta-sync cursor)
  deleted          BOOLEAN      NOT NULL DEFAULT FALSE,
  CHECK (watched_episodes <= total_episodes)
);

CREATE INDEX IF NOT EXISTS idx_titles_device_updated ON titles (device_id, server_updated_at);

CREATE TABLE IF NOT EXISTS watch_parties (
  id          UUID PRIMARY KEY,
  device_id   VARCHAR(64)  NOT NULL,
  name        VARCHAR(100) NOT NULL,
  party_date  TIMESTAMPTZ  NOT NULL,
  location    VARCHAR(120) NOT NULL,
  notes       TEXT         NOT NULL DEFAULT '',
  guests      JSONB        NOT NULL DEFAULT '[]'::jsonb,
  title_ids   JSONB        NOT NULL DEFAULT '[]'::jsonb,
  status      VARCHAR(20)  NOT NULL DEFAULT 'upcoming' CHECK (status IN ('upcoming','done','cancelled')),
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted     BOOLEAN      NOT NULL DEFAULT FALSE
);

CREATE INDEX IF NOT EXISTS idx_parties_device_updated ON watch_parties (device_id, server_updated_at);
