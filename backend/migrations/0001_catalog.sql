-- Draft D1 schema; not deployed.
PRAGMA foreign_keys = ON;
CREATE TABLE speakers (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL
);
CREATE TABLE episodes (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  speaker_id TEXT REFERENCES speakers(id),
  description TEXT NOT NULL DEFAULT '',
  duration_seconds INTEGER CHECK (duration_seconds > 0),
  source_url TEXT,
  audio_key TEXT,
  rights_status TEXT NOT NULL DEFAULT 'pending' CHECK (rights_status IN ('pending','approved','rejected')),
  rights_reference TEXT,
  download_allowed INTEGER NOT NULL DEFAULT 0 CHECK (download_allowed IN (0,1)),
  music_free INTEGER NOT NULL DEFAULT 0 CHECK (music_free IN (0,1)),
  ads_free INTEGER NOT NULL DEFAULT 0 CHECK (ads_free IN (0,1)),
  reviewed INTEGER NOT NULL DEFAULT 0 CHECK (reviewed IN (0,1)),
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','withdrawn')),
  CHECK (status <> 'published' OR (
    rights_status = 'approved' AND rights_reference IS NOT NULL
    AND music_free = 1 AND ads_free = 1 AND reviewed = 1
    AND audio_key IS NOT NULL AND duration_seconds IS NOT NULL
  ))
);
CREATE INDEX episodes_public ON episodes(status, title);
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);
CREATE TABLE episode_categories (
  episode_id TEXT NOT NULL REFERENCES episodes(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
  PRIMARY KEY (episode_id, category_id)
);
-- Public API must never expose private rights_reference.
