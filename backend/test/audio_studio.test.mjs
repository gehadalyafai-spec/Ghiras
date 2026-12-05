import test from 'node:test';
import assert from 'node:assert/strict';
import {options,youtubeUrl,httpsUrl,ffmpegArgs} from '../tools/audio_studio_core.mjs';
test('rights, quality and ranges are validated',()=>{
 assert.throws(()=>options({qualities:[64]}));
 assert.throws(()=>options({rights:true,qualities:[1]}));
 assert.throws(()=>options({rights:true,qualities:[64],start:10,end:5}));
 assert.throws(()=>options({rights:true,qualities:[64],split:5}));
 assert.deepEqual(options({rights:true,qualities:[64,64,128]}).qualities,[64,128]);
});
test('youtube input becomes a single canonical video',()=>{
 assert.equal(youtubeUrl('https://youtu.be/abcdefghijk?list=abc'),'https://www.youtube.com/watch?v=abcdefghijk');
 assert.throws(()=>youtubeUrl('https://youtube.com.evil.test/watch?v=abcdefghijk'));
 assert.throws(()=>youtubeUrl('https://www.youtube.com/playlist?list=abc'));
 assert.throws(()=>httpsUrl('http://example.com/audio.mp3'));
 assert.throws(()=>httpsUrl('https://u:p@example.com/audio.mp3'));
});
test('conversion arguments are literal, bounded and support segment output',()=>{
 const o=options({rights:true,qualities:[64],mono:true,normalize:true,start:10,end:60,split:30});
 const a=ffmpegArgs(['file name.mp4'],o,64,'out-%03d.mp3');
 assert.ok(a.includes('file name.mp4'));assert.ok(a.includes('file,pipe'));
 assert.ok(a.includes('64k'));assert.ok(a.includes('segment'));
 assert.ok(a.some(x=>x.includes('atrim=start=10:end=60')));
 assert.equal(a.at(-1),'out-%03d.mp3');
});

test('merged audio applies filters inside a single complex graph',()=>{
 const o=options({rights:true,qualities:[96],mono:true,normalize:true,start:2,end:20});
 const a=ffmpegArgs(['a.mp3','b.mp3'],o,96,'out.mp3');
 assert.ok(!a.includes('-af'));
 const g=a[a.indexOf('-filter_complex')+1];
 assert.ok(g.includes('concat=n=2:v=0:a=1,atrim=start=2:end=20'));
 assert.ok(g.includes('loudnorm='));
 assert.ok(g.endsWith('[merged]'));
});
