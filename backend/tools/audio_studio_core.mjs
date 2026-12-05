// Pure validation and argument construction for the local audio workstation.
export const QUALITIES=[32,48,64,96,128,192,320];
export const MAX_INPUT=500*1024*1024, MAX_OUTPUT=200*1024*1024;
export const FORMATS='aac,asf,flac,matroska,webm,mov,mp3,mpeg,mpegts,ogg,wav,avi,flv';
export function youtubeUrl(value){
  const u=httpsUrl(value);
  let id='';
  if(u.hostname==='youtu.be')id=u.pathname.split('/')[1];
  else if(['youtube.com','www.youtube.com','m.youtube.com'].includes(u.hostname)){
    if(u.pathname==='/watch')id=u.searchParams.get('v');
    else if(/^\/(shorts|live)\//.test(u.pathname))id=u.pathname.split('/')[2];
  }
  if(!/^[A-Za-z0-9_-]{11}$/.test(id||''))throw Error('رابط فيديو يوتيوب منفرد غير صالح');
  return 'https://www.youtube.com/watch?v='+id;
}
export function httpsUrl(value){
  if(typeof value!=='string'||value.length>2048)throw Error('رابط غير صالح');
  const u=new URL(value);
  if(u.protocol!=='https:'||u.username||u.password||u.port)throw Error('يجب استخدام HTTPS دون بيانات دخول أو منفذ مخصص');
  return u;
}
export function options(value){
  if(!value||value.rights!==true)throw Error('أكد الإذن بالتحويل والاستخدام أولًا');
  const qualities=[...new Set(value.qualities||[])];
  if(!qualities.length||qualities.some(q=>!QUALITIES.includes(q)))throw Error('اختر جودة صحيحة');
  const numeric=(n,max)=>{if(typeof n!=='number'||!Number.isFinite(n)||n<0||n>max)throw Error('قيمة زمنية غير صالحة');return n;};
  const start=numeric(value.start??0,86400),end=numeric(value.end??0,86400),split=numeric(value.split??0,86400);
  if(end&&end<=start)throw Error('وقت النهاية يجب أن يكون بعد البداية');
  if(split&&split<30)throw Error('الجزء لا يقل عن 30 ثانية');
  return {qualities,start,end,split,mono:value.mono===true,normalize:value.normalize===true,silence:value.silence===true,denoise:value.denoise===true};
}
export function ffmpegArgs(inputs,o,quality,output){
  if(!inputs.length||inputs.length>10||!QUALITIES.includes(quality))throw Error('Invalid conversion request');
  const args=['-hide_banner','-nostdin','-y','-loglevel','error','-progress','pipe:1','-nostats'];
  for(const input of inputs)args.push('-protocol_whitelist','file,pipe','-format_whitelist',FORMATS,'-i',input);
  const filters=[];
  if(o.start||o.end)filters.push('atrim=start='+o.start+(o.end?':end='+o.end:''),'asetpts=PTS-STARTPTS');
  if(o.denoise)filters.push('afftdn');
  if(o.silence)filters.push('silenceremove=stop_periods=-1:stop_duration=2:stop_threshold=-50dB');
  if(o.normalize)filters.push('loudnorm=I=-16:TP=-1.5:LRA=11');
  if(inputs.length>1){
    const channels=o.mono?'mono':'stereo';
    const graph=inputs.map((_,i)=>'['+i+':a:0]aresample=44100,aformat=sample_fmts=fltp:channel_layouts='+channels+'[a'+i+']').join(';')+';'+inputs.map((_,i)=>'[a'+i+']').join('')+'concat=n='+inputs.length+':v=0:a=1'+(filters.length?','+filters.join(','):'')+'[merged]';
    args.push('-filter_complex',graph,'-map','[merged]');
  }else{
    args.push('-map','0:a:0');
    if(filters.length)args.push('-af',filters.join(','));
  }
  args.push('-vn','-sn','-dn','-map_metadata','-1','-c:a','libmp3lame','-b:a',quality+'k','-ac',o.mono?'1':'2','-ar','44100','-threads','2');
  if(o.split)args.push('-f','segment','-segment_time',String(o.split),'-reset_timestamps','1');
  else args.push('-f','mp3');
  return [...args,output];
}
