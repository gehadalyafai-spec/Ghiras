-- Additive curated selection and indexes; no existing rows modified.
CREATE TABLE featured_episodes (
  episode_id TEXT PRIMARY KEY REFERENCES episodes(id) ON DELETE CASCADE,
  selected_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX episodes_category_status ON episodes(category_id,status);
CREATE INDEX episodes_speaker_status ON episodes(speaker_id,status);
CREATE INDEX episodes_audio_key ON episodes(audio_key);
