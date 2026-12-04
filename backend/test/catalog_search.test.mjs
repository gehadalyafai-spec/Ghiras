import test from 'node:test';
import assert from 'node:assert/strict';
import {normalizeSearch,publicSearch} from '../src/catalog_search.mjs';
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
