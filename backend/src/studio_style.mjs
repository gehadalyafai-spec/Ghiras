// Shared visual vocabulary with Flutter Riwaq; no CDN or framework runtime.
export const studioStyle = String.raw`
:root{--ink:#182b39;--muted:#596874;--paper:#f5f1e8;--gold:#ba8b56;--line:#dedbd2;--surface:#fffdf8;--nav:#111c28}
body{font:15px system-ui,sans-serif;background:var(--paper);color:var(--ink)}
header{background:var(--nav);color:#f7f1e7;padding:22px max(24px,calc((100vw - 1500px)/2));border-bottom:3px solid var(--gold);display:flex;align-items:center;justify-content:space-between;gap:18px}
header h1{font-size:25px;letter-spacing:-.5px;margin:0}header p{font-size:13px;color:#c4cbd0;margin:4px 0 0}
.studio-tag{font-size:12px;color:#f0d7aa;border:1px solid #56616a;padding:8px 12px;border-radius:4px}
main{max-width:1560px;padding:20px 26px 60px}.workspace{grid-template-columns:228px minmax(0,1fr);gap:24px}
.side{background:var(--nav);border-radius:8px;top:16px;padding:18px 10px;gap:3px;min-height:490px;align-content:start}
.side strong{color:#f0d7aa;font-size:12px;font-weight:600;padding:14px 12px 20px}.side button{border-radius:4px;padding:12px 14px;border-inline-start:3px solid transparent;font-size:14px}
.side button[aria-current=true]{background:#293a49;color:#fff;border-inline-start-color:#ba8b56}.side small{color:#a9b5be;margin-top:18px}
section{background:var(--surface);border:1px solid var(--line);border-radius:8px;padding:22px;box-shadow:0 3px 12px #182b3905}
.session-shell{padding:14px 18px;margin-bottom:20px}.session-shell>.toolbar{gap:12px}.session-shell>.toolbar>button{flex:0 1 auto;min-width:130px}.session-shell>.toolbar>span{font-size:13px}.session-shell #message{font-size:13px;color:var(--muted);margin:8px 0}
.stats{grid-template-columns:repeat(auto-fit,minmax(125px,1fr));gap:0;border-top:1px solid var(--line)}
.stat{background:transparent;border-radius:0;border-inline-end:1px solid var(--line);padding:14px 12px;font-size:12px;color:var(--muted)}
.stat strong{color:var(--ink);font-size:26px;font-weight:650;font-variant-numeric:tabular-nums;line-height:1.5}
.publication-summary{border-top:1px solid var(--line);padding-top:14px;display:grid;gap:8px}.publication-summary>strong{font-size:12px}.publication-bar{display:flex;height:9px;gap:2px;overflow:hidden;border-radius:3px}.publication-segment{flex-basis:0;background:#bca988}.publication-segment[data-state=published]{background:#416b6b}.publication-segment[data-state=withdrawn]{background:#a56754}.publication-legend{display:flex;gap:18px;flex-wrap:wrap;font-size:12px;color:var(--muted)}.stat[data-stat="published"] strong{color:#386a65}.stat[data-stat="pending"] strong{color:#95612f}
h2{font-size:24px;letter-spacing:-.4px}.section-head{align-items:start;padding-bottom:14px;border-bottom:1px solid var(--line);margin-bottom:16px}
.section-head h2{margin:0}.section-kicker{display:block;color:var(--muted);font-size:12px;margin-bottom:4px}
button{border-radius:5px;padding:10px 14px;background:var(--ink);font-size:14px;transition:background .15s}
button.alt{background:#eee9df;color:var(--ink)}button:not(:disabled):hover{filter:brightness(.94)}
input:not([type=checkbox]),select,textarea{border-radius:5px;border-color:#d5d4cb;background:#fffdf9;min-width:0}input[type=file]{padding:12px;background:#f4eee2;border:1px dashed #ba8b56}input[type=hidden]{display:none}
#libraryPanel>.toolbar{display:grid;grid-template-columns:minmax(0,2fr) minmax(110px,1fr) auto;gap:10px}
#items{margin:20px 0;border-top:1px solid var(--line)}
#items article{display:grid;grid-template-columns:minmax(0,1fr) minmax(115px,auto);gap:12px 20px;padding:18px 2px;border-top:0;border-bottom:1px solid var(--line)}
#items article .summary{min-width:0;overflow-wrap:anywhere}
#items article .summary strong{font-size:17px;font-weight:650;display:block;margin:4px 0}
#items article p{font-size:13px;color:var(--muted)}
.row-actions{display:flex;flex-wrap:wrap;align-items:center;justify-content:flex-end;gap:6px;max-width:340px}
.row-actions button{font-size:12px;padding:8px 10px}.row-actions button.primary-action{background:var(--ink)}
.status-label{display:inline-flex;font-size:11px;font-weight:650;line-height:1.5;padding:2px 8px;background:#eee9df;color:#695944;border-radius:3px}
.status-label[data-state=published]{background:#dcece4;color:#23534a}.status-label[data-state=withdrawn]{background:#f0e4de;color:#864f43}
.file-panel,.editor-block{border-radius:6px;padding:22px;border:1px solid var(--line);background:var(--surface)}
.file-panel{background:#f0ede4;border-top:3px solid var(--gold)}.editor-block h3,.file-panel h3{font-size:18px}
.duration-box{border-radius:6px;border:1px solid var(--line)}.duration-display{font-variant-numeric:tabular-nums;color:var(--ink)}
.checks{background:#f4f1e9;border-radius:6px}.editor-actions{position:sticky;bottom:0;background:var(--surface);border-top:1px solid var(--line);padding:14px 0;z-index:2}
#upload{background:var(--ink)}progress{accent-color:#416b6b}
dialog{border-radius:10px;background:var(--surface)}dialog::backdrop{background:#111c28a8}
@media(max-width:1000px){main{padding:16px}.workspace{grid-template-columns:180px minmax(0,1fr);gap:14px}.row-actions{max-width:220px}}
@media(max-width:760px){header{padding:16px;align-items:flex-start}.studio-tag{display:none}.workspace{display:flex;flex-direction:column}.side{min-height:0;position:static;width:100%;display:flex;flex-wrap:nowrap;overflow:auto;padding:8px;gap:4px}.side strong,.side small{display:none}.side button{white-space:nowrap;flex:0 0 auto;min-width:0}.workspace-content{width:100%}section{padding:14px}.session-shell .toolbar{display:flex;flex-wrap:wrap}.session-shell>.toolbar>button{flex:1}.stats{grid-template-columns:repeat(2,minmax(0,1fr))}.stat{padding:10px}.stat strong{font-size:21px}#items article{grid-template-columns:1fr}.row-actions{max-width:none;justify-content:flex-start}#libraryPanel>.toolbar{grid-template-columns:1fr 1fr}#libraryPanel>.toolbar>#query{grid-column:1/-1}.file-panel,.editor-block{padding:14px}}
@media(prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
`;
