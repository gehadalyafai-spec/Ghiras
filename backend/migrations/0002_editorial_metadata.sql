-- Additive migration; existing episodes and reviews remain intact.
ALTER TABLE episodes ADD COLUMN category_id TEXT REFERENCES categories(id);
ALTER TABLE episodes ADD COLUMN series_title TEXT NOT NULL DEFAULT '';
ALTER TABLE episodes ADD COLUMN series_number INTEGER NOT NULL DEFAULT 0 CHECK (series_number BETWEEN 0 AND 9999);
ALTER TABLE episodes ADD COLUMN revision TEXT NOT NULL DEFAULT '';
CREATE INDEX episodes_series ON episodes(series_title, speaker_id, series_number);
INSERT OR IGNORE INTO categories(id,name) VALUES
('hearts','رقائق القلوب'),('repentance','التوبة والإنابة'),('purification','تزكية النفس'),
('names','أسماء الله الحسنى'),('afterlife','اليوم الآخر'),('biography','السيرة والقدوات'),
('patience','الصبر والابتلاء'),('knowledge','مجالس العلم');
