export type Row=Record<string,string|number|boolean|null>;
export const base=()=>localStorage.getItem('fin.api')||'http://localhost:5119';
export async function api<T>(path:string,init?:RequestInit):Promise<T>{const r=await fetch(base()+ '/api/'+path,init);if(!r.ok){let message=`Request failed (${r.status})`;try{const j=await r.json();message=j.message||j.title||message}catch{}throw Error(message)}return (r.status===204?undefined:await r.json()) as T}
export const json=(method:string,data:unknown):RequestInit=>({method,headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});
export const val=(r:Row|undefined,k:string)=>r?.[k]??r?.[k[0].toLowerCase()+k.slice(1)]??null;
export const str=(r:Row|undefined,k:string)=>String(val(r,k)??'');
export const num=(r:Row|undefined,k:string)=>Number(val(r,k)??0);
