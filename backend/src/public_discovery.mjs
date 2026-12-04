const joins=" FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id";
const groups={
  categories:{name:'c.name',where:"c.name IS NOT NULL AND c.name<>''",group:'c.name',speaker:"''"},
  speakers:{name:'s.name',where:"s.name IS NOT NULL AND s.name<>''",group:'s.name',speaker:"''"},
  series:{name:'e.series_title',where:"e.series_title<>''",group:"e.series_title,COALESCE(s.name,'')",speaker:"COALESCE(s.name,'')"}
};
export async function publicDirectory(db,kind,page,visible){
  if(!Object.hasOwn(groups,kind)||!Number.isInteger(page)||page<1||page>500)throw new RangeError('invalid directory');
  const g=groups[kind];
  const {results}=await db.prepare("SELECT "+g.name+" AS name,"+g.speaker+" AS speaker,COUNT(*) AS total,SUM(e.duration_seconds) AS seconds"+joins+" WHERE "+visible+" AND "+g.where+" GROUP BY "+g.group+" ORDER BY name,speaker LIMIT 31 OFFSET ?").bind((page-1)*30).all();
  return {items:results.slice(0,30),next_page:results.length>30&&page<500?page+1:null};
}
export async function selectedEpisodes(db,visible,publicFields){
  const {results}=await db.prepare("SELECT "+publicFields+joins+" JOIN featured_episodes f ON f.episode_id=e.id WHERE "+visible+" ORDER BY f.priority DESC,f.selected_at DESC,e.id LIMIT 12").all();
  return results;
}
// Never changes publication status or rights. A single SQLite write enforces the cap.
export async function setFeatured(db,id,enabled,visible){
  if(!enabled){
    await db.prepare('DELETE FROM featured_episodes WHERE episode_id=?').bind(id).run();
    return true;
  }
  const result=await db.prepare("INSERT INTO featured_episodes(episode_id) SELECT e.id FROM episodes e WHERE e.id=? AND "+visible+" AND (SELECT COUNT(*) FROM featured_episodes)<12 ON CONFLICT(episode_id) DO NOTHING").bind(id).run();
  if(result.meta.changes===1)return true;
  const existing=await db.prepare("SELECT f.episode_id FROM featured_episodes f JOIN episodes e ON e.id=f.episode_id WHERE e.id=? AND "+visible).bind(id).first();
  return !!existing;
}
