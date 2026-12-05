import test from 'node:test';
import assert from 'node:assert/strict';
import {adminHtml,accessAdminHtml} from '../src/admin.mjs';
import {readFile} from 'node:fs/promises';
import worker from '../src/worker.mjs';
test('studio is available in both admin variants and checks the frame origin and nonce',()=>{
 for(const html of [adminHtml,accessAdminHtml]){
  assert.match(html,/id="studioFrame"/);
  assert.match(html,/event\.origin!==studioOrigin/);
  assert.match(html,/event\.source!==studioFrame\.contentWindow/);
  assert.match(html,/d\.nonce!==studioNonce/);
  assert.match(html,/await byId\('upload'\)\.onclick\(\)/);
  assert.match(html,/await form\.onsubmit/);
 }
});
test('local worker permits only the loopback studio frame, remains non-embeddable',async()=>{
 const response=await worker.fetch(new Request('https://example.test/admin'),{});
 const csp=response.headers.get('Content-Security-Policy');
 assert.ok(csp?.includes('frame-src http://127.0.0.1:18787'));
 assert.ok(csp?.includes("frame-ancestors 'none'"));
});
test('local UI transfer does not require cloud credentials',async()=>{
 const ui=await readFile(new URL('../tools/audio_studio_ui.js',import.meta.url),'utf8');
 assert.ok(ui.includes('window.parent.postMessage'));
 assert.ok(ui.includes('event.origin!==parentOrigin'));
 assert.ok(!ui.includes('ADMIN_TOKEN'));
});
