// The administrator must verify these facts; never infer permission from a file.
export function publicationIssues(row) {
  const missing=[];
  if(row.rights_status!=='approved')missing.push('rights_approval');
  if(typeof row.rights_reference!=='string'||!row.rights_reference.trim())missing.push('rights_reference');
  if(row.music_free!==1)missing.push('music_review');
  if(row.ads_free!==1)missing.push('ads_review');
  if(row.reviewed!==1)missing.push('content_review');
  if(!row.audio_key)missing.push('audio_file');
  if(!Number.isSafeInteger(row.duration_seconds)||row.duration_seconds<1||row.duration_seconds>86400)missing.push('duration');
  return missing;
}
