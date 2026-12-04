import test from 'node:test';
import assert from 'node:assert/strict';
import {runInNewContext} from 'node:vm';
import {bulkHelperScript} from '../src/bulk_import.mjs';
const helpers=runInNewContext(bulkHelperScript+'\ncreateBulkQueueHelpers()');
test('bulk import accepts supported audio and limits size',()=>{
  assert.equal(helpers.inspectFile({name:'درس.MP3',size:12}).title,'درس');
  assert.equal(helpers.inspectFile({name:'file.exe',size:12}).error,'صيغة غير مدعومة');
  assert.ok(helpers.inspectFile({name:'a.mp3',size:helpers.maxBytes+1}).error);
  assert.ok(helpers.inspectFile({name:'a.mp3',size:0}).error);
});
test('bulk payload never grants publication or download permissions',()=>{
  const row={id:'one',title:'درس',duration:'240',key:'audio/one.mp3',reviewed:true,rights_approved:true};
  const common={speaker:'متحدث',category:'knowledge',series:'زاد',rights_approved:true};
  const result=helpers.draftPayload(row,common);
  assert.equal(result.duration_seconds,240);
  assert.equal(result.id,'one');
  assert.equal(result.audio_key,'audio/one.mp3');
  for(const key of ['rights_approved','music_free','ads_free','reviewed','download_allowed'])assert.equal(result[key],false);
  assert.equal(result.rights_reference,'');
  assert.throws(()=>helpers.draftPayload({...row,duration:''},common));
  assert.throws(()=>helpers.draftPayload({...row,key:''},common));
});
