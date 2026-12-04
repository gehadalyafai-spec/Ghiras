
const joins=" FROM episodes e LEFT JOIN speakers s ON e.speaker_id=s.id LEFT JOIN categories c ON e.category_id=c.id";
const aggregate="COUNT(e.id) AS total,COALESCE(SUM(e.status='published'),0) AS published,COALESCE(SUM(e.status='draft'),0) AS drafts,COALESCE(SUM(e.duration_seconds),0) AS seconds";
const directorySql={
  speakers:"SELECT s.id,s.name,"+aggregate+" FROM speakers s LEFT JOIN episodes e ON e.speaker_id=s.id GROUP BY s.id,s.name ORDER BY s.name,s.id",
  categories:"SELECT c.id,c.name,"+aggregate+" FROM categories c LEFT JOIN episodes e ON e.category_id=c.id GROUP BY c.id,c.name ORDER BY c.name,c.id",
  series:"SELECT COALESCE(e.speaker_id,'') AS id,e.series_title AS name,COALESCE(s.name,'') AS speaker,"+aggregate+joins+" WHERE e.series_title<>'' GROUP BY e.series_title,e.speaker_id,s.name ORDER BY e.series_title,e.speaker_id"
};
export async function readDirectory(db,kind,page){
  if(!Object.hasOwn(directorySql,kind)||!Number.isInteger(page)||page<1||page>500)throw new RangeError('invalid directory');
  const {results}=await db.prepare(directorySql[kind]+" LIMIT 31 OFFSET ?").bind((page-1)*30).all();
  return {items:results.slice(0,30),next_page:results.length>30&&page<500?page+1:null};
}
export function directoryFilter(kind,id,series){
  if(!kind)return {sql:'',args:[]};
  if(id.length>100||series.length>150)throw new RangeError('invalid group');
  if(kind==='speakers'&&id)return {sql:' AND e.speaker_id=?',args:[id]};
  if(kind==='categories'&&id)return {sql:' AND e.category_id=?',args:[id]};
  if(kind==='series'&&series)return {sql:" AND e.series_title=? AND COALESCE(e.speaker_id,'')=?",args:[series,id]};
  throw new RangeError('invalid group');
}
// Audit only: one bounded R2 page, no object deletion or authorization changes.
export async function inspectStorage(db,bucket,cursor,kind='audio'){
  if(!['audio','covers'].includes(kind))throw new RangeError('invalid storage kind');
  const column=kind==='covers'?'cover_key':'audio_key';
  const page=await bucket.list({prefix:kind+'/',limit:50,...(cursor?{cursor}:{})});
  const objects=page.objects||[];
  let used=new Set();
  if(objects.length){
    const placeholders=objects.map(()=>'?').join(',');
    const {results}=await db.prepare('SELECT DISTINCT '+column+' FROM episodes WHERE '+column+' IN ('+placeholders+')').bind(...objects.map(o=>o.key)).all();
    used=new Set(results.map(row=>row[column]));
  }
  const items=objects.map(o=>({key:o.key,bytes:o.size,referenced:used.has(o.key),uploaded:o.uploaded instanceof Date?o.uploaded.toISOString():null}));
  return {items,bytes:items.reduce((sum,o)=>sum+o.bytes,0),unreferenced:items.filter(o=>!o.referenced).length,next_cursor:page.truncated?page.cursor:null};
}
