const replacements=[['أ','ا'],['إ','ا'],['آ','ا'],['ٱ','ا'],['ى','ي'],['ـ',''],['َ',''],['ُ',''],['ِ',''],['ّ',''],['ْ',''],['ً',''],['ٌ',''],['ٍ',''],['ٰ','']];
export function normalizeSearch(value){
  let result=value.toLowerCase();
  for(const [from,to] of replacements)result=result.replaceAll(from,to);
  return result.replace(/\s+/gu,' ').trim();
}
export function publicSearch(query){
  // User text is always bound, never interpolated in SQL.
  const tokens=normalizeSearch(query).split(' ').filter(Boolean);
  if(tokens.length>8)throw new RangeError('too many terms');
  if(!tokens.length)return {sql:'',args:[]};
  let expression="lower(COALESCE(e.title,'')||' '||COALESCE(s.name,'')||' '||COALESCE(c.name,'')||' '||COALESCE(e.series_title,'')||' '||COALESCE(e.description,''))";
  for(const [from,to] of replacements)expression="replace("+expression+",'"+from+"','"+to+"')";
  return {sql:tokens.map(()=> 'instr('+expression+',?)>0').join(' AND '),args:tokens};
}

// The FTS index narrows candidates. The original exact substring predicate remains
// the final check, including short terms and punctuation.
export function indexedPublicSearch(query){
  const original=publicSearch(query);
  const terms=original.args.filter(word=>Array.from(word).length>=3&&/^[\p{L}\p{N}]+$/u.test(word));
  if(!terms.length)return original;
  const match=terms.map(word=>'"'+word+'"').join(' AND ');
  return {sql:'e.id IN (SELECT episode_id FROM episode_search WHERE episode_search MATCH ?) AND ('+original.sql+')',args:[match,...original.args]};
}
