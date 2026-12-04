export const directoryAdminScript = String.raw`
const directoryTitles={speakers:'المتحدثون',series:'السلاسل العلمية والإيمانية',categories:'التصنيفات'};
let directoryKind='speakers',directoryPage=1,directoryNext=null,groupFilter=null,storageCursor=null,storageStarted=false,storageKind='audio';
function durationLabel(value){const n=Math.max(0,Number(value)||0);return Math.floor(n/3600)+' س '+Math.floor(n%3600/60)+' د';}
function bytesLabel(value){return (Number(value)/1048576).toLocaleString('ar',{maximumFractionDigits:2})+' MiB';}
function renderGroupFilter(){const box=byId('groupFilter');box.hidden=!groupFilter;byId('groupLabel').textContent=groupFilter?'عرض: '+groupFilter.label:'';}
function renderDirectory(data){
  const root=byId('directoryRows');root.replaceChildren();
  for(const row of data.items){
    const article=document.createElement('article'),summary=document.createElement('div'),title=document.createElement('strong'),meta=document.createElement('p'),button=document.createElement('button');
    summary.className='summary';title.textContent=row.name;
    meta.textContent=[row.speaker||'',row.total+' صوتية',row.published+' منشورة',row.drafts+' مسودة',durationLabel(row.seconds)].filter(Boolean).join(' · ');
    summary.append(title,meta);button.textContent='عرض الصوتيات';button.className='alt';button.onclick=()=>{
      if(busy)return;
      groupFilter={kind:directoryKind,id:row.id,series:directoryKind==='series'?row.name:'',label:row.name+(row.speaker?' — '+row.speaker:'')};
      renderGroupFilter();byId('query').value='';byId('status').value='';page=1;showPanel('libraryPanel');perform(refresh);
    };
    article.append(summary,button);
    if(directoryKind==='categories'){
      const edit=document.createElement('button');edit.className='alt';edit.textContent='تعديل الاسم';edit.onclick=()=>perform(async()=>{const name=prompt('اسم التصنيف',row.name);if(name===null||name.trim()===row.name)return;if(!name.trim()||name.trim().length>150)throw Error('أدخل اسمًا صحيحًا.');await api('categories/'+encodeURIComponent(row.id),{name:name.trim(),previous:row.name});await refresh();await loadDirectory();message.textContent='تم تعديل اسم التصنيف.';});article.append(edit);
    }
    root.append(article);
  }
  if(!data.items.length)root.textContent='لا توجد عناصر في هذا القسم.';
  directoryNext=data.next_page;byId('directoryPage').textContent='صفحة '+directoryPage;
}
async function loadDirectory(){
  byId('directoryTitle').textContent=directoryTitles[directoryKind];
  byId('categoryCreate').hidden=directoryKind!=='categories';
  byId('directoryRows').textContent='جارٍ استرجاع البيانات...';directoryNext=null;
  try{renderDirectory(await api('directory?'+new URLSearchParams({kind:directoryKind,page:String(directoryPage)})));}
  catch(e){byId('directoryRows').textContent=e.message;throw e;}
}
for(const button of document.querySelectorAll('[data-directory]'))button.onclick=()=>{
  if(busy)return;directoryKind=button.dataset.directory;directoryPage=1;showPanel('directoryPanel');perform(loadDirectory);
};
byId('directoryRefresh').onclick=()=>perform(loadDirectory);
byId('directoryPrev').onclick=()=>{if(!busy&&directoryPage>1){directoryPage--;perform(loadDirectory);}};
byId('directoryNext').onclick=()=>{if(!busy&&directoryNext){directoryPage=directoryNext;perform(loadDirectory);}};
byId('clearGroup').onclick=()=>{if(!busy){groupFilter=null;renderGroupFilter();page=1;perform(refresh);}};
byId('categoryCreate').onsubmit=e=>{
  e.preventDefault();perform(async()=>{
    const name=byId('categoryName').value.trim();if(!name)throw Error('أدخل اسم التصنيف.');
    await api('categories',{name});byId('categoryName').value='';await refresh();await loadDirectory();message.textContent='تمت إضافة التصنيف.';
  });
};
async function loadStorage(cursor=''){
  storageKind=byId('storageKind').value;
  const root=byId('storageRows');root.textContent='جارٍ فحص صفحة من التخزين...';
  storageCursor=null;storageStarted=false;
  try{
    const data=await api('storage?'+new URLSearchParams({cursor,kind:storageKind}));
    root.replaceChildren();
    byId('storageSummary').textContent=data.items.length+' ملفًا في هذه الصفحة · '+bytesLabel(data.bytes)+' · '+data.unreferenced+' غير مرتبطة حاليًا';
    for(const row of data.items){
      const article=document.createElement('article'),summary=document.createElement('div'),key=document.createElement('strong'),meta=document.createElement('p');
      summary.className='summary';key.textContent=row.key;key.dir='ltr';key.style.overflowWrap='anywhere';
      meta.textContent=bytesLabel(row.bytes)+' · '+(row.referenced?'مرتبط بصوتية':'غير مرتبط حاليًا — لا يعني أنه آمن للحذف');
      summary.append(key,meta);article.append(summary);root.append(article);
    }
    if(!data.items.length)root.textContent='لا توجد ملفات في هذه الصفحة.';
    storageCursor=data.next_cursor;storageStarted=true;
  }catch(e){root.textContent=e.message;byId('storageSummary').textContent='';throw e;}
}
byId('storageKind').onchange=()=>{storageStarted=false;storageCursor=null;byId('storageRows').replaceChildren();byId('storageSummary').textContent='';updateDirectoryControls();};
byId('storageScan').onclick=()=>perform(()=>loadStorage());
byId('storageNext').onclick=()=>{if(!busy&&storageCursor)perform(()=>loadStorage(storageCursor));};
function updateDirectoryControls(){
  for(const id of ['directoryRefresh','clearGroup','categoryName','categoryAdd','storageScan','storageKind'])byId(id).disabled=busy;
  byId('directoryPrev').disabled=busy||directoryPage<=1;
  byId('directoryNext').disabled=busy||!directoryNext;
  byId('storageNext').disabled=busy||!storageStarted||!storageCursor;
  for(const button of byId('directoryRows').querySelectorAll('button'))button.disabled=busy;
}
function resetDirectorySession(){
  groupFilter=null;renderGroupFilter();directoryPage=1;directoryNext=null;storageCursor=null;storageStarted=false;
  byId('directoryRows').replaceChildren();byId('storageRows').replaceChildren();byId('storageSummary').textContent='';byId('categoryName').value='';
}
`;
