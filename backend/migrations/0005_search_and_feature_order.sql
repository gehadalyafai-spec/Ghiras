-- Rebuildable trigram search index; original episode records remain the authority.
ALTER TABLE featured_episodes ADD COLUMN priority INTEGER NOT NULL DEFAULT 0 CHECK(priority BETWEEN 0 AND 100);
CREATE VIEW episode_search_source AS SELECT e.id AS episode_id,replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(lower(COALESCE(e.title,'')||' '||COALESCE(s.name,'')||' '||COALESCE(c.name,'')||' '||COALESCE(e.series_title,'')||' '||COALESCE(e.description,'')),'أ','ا'),'إ','ا'),'آ','ا'),'ٱ','ا'),'ى','ي'),'ـ',''),'َ',''),'ُ',''),'ِ',''),'ّ',''),'ْ',''),'ً',''),'ٌ',''),'ٍ',''),'ٰ','') AS text FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id;
CREATE VIRTUAL TABLE episode_search USING fts5(episode_id UNINDEXED, text, tokenize='trigram');
INSERT INTO episode_search(episode_id,text) SELECT episode_id,text FROM episode_search_source;
CREATE TRIGGER episode_search_insert AFTER INSERT ON episodes BEGIN
  INSERT INTO episode_search(episode_id,text) SELECT episode_id,text FROM episode_search_source WHERE episode_id=NEW.id;
END;
CREATE TRIGGER episode_search_update AFTER UPDATE OF title,description,speaker_id,category_id,series_title ON episodes BEGIN
  DELETE FROM episode_search WHERE episode_id=OLD.id;
  INSERT INTO episode_search(episode_id,text) SELECT episode_id,text FROM episode_search_source WHERE episode_id=NEW.id;
END;
CREATE TRIGGER episode_search_delete AFTER DELETE ON episodes BEGIN
  DELETE FROM episode_search WHERE episode_id=OLD.id;
END;
CREATE TRIGGER episode_search_speaker AFTER UPDATE OF name ON speakers BEGIN
  DELETE FROM episode_search WHERE episode_id IN (SELECT id FROM episodes WHERE speaker_id=NEW.id);
  INSERT INTO episode_search(episode_id,text) SELECT episode_id,text FROM episode_search_source WHERE episode_episode_id IN (SELECT id FROM episodes WHERE speaker_id=NEW.id);
END;
CREATE TRIGGER episode_search_category AFTER UPDATE OF name ON categories BEGIN
  DELETE FROM episode_search WHERE episode_id IN (SELECT id FROM episodes WHERE category_id=NEW.id);
  INSERT INTO episode_search(episode_id,text) SELECT episode_id,text FROM episode_search_source WHERE episode_episode_id IN (SELECT id FROM episodes WHERE category_id=NEW.id);
END;
