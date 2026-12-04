import test from 'node:test';
import assert from 'node:assert/strict';
import {normalizeSearch,publicSearch,indexedPublicSearch} from '../src/catalog_search.mjs';
test('search normalizes common Arabic diacritics and letter variants',()=>{
  assert.equal(normalizeSearch('  أَحْمَد   إِلَى  '),'احمد الي');
  const result=publicSearch('أحمد القلب');
  assert.deepEqual(result.args,['احمد','القلب']);
  assert.match(result.sql,/ AND /);
  assert.ok(!result.sql.includes('احمد'));
});
test('search terms are bounded',()=>{
  assert.throws(()=>publicSearch('a b c d e f g h i'),RangeError);
  assert.deepEqual(publicSearch('  '),{sql:'',args:[]});
});

test('FTS candidates retain exact filters and bind safe literals',()=>{
  const search=indexedPublicSearch('أحمد في القلب');
  assert.match(search.sql,/episode_search MATCH \?/);
  assert.deepEqual(search.args,['"احمد" AND "القلب"','احمد','في','القلب']);
  assert.deepEqual(indexedPublicSearch('في'),publicSearch('في'));
  assert.deepEqual(indexedPublicSearch("test' OR 1=1"),publicSearch("test' OR 1=1"));
});
