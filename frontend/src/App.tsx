import {useLedger,pages,icons,Tag} from "./ledger";
import Dashboard from "./pages/Dashboard";
import UploadFiles from "./pages/UploadFiles";
import ReviewImportedData from "./pages/ReviewImportedData";
import ReconciliationResults from "./pages/ReconciliationResults";
import ReviewUnmatched from "./pages/ReviewUnmatched";
import Settings from "./pages/Settings";
export default function App(){
const state=useLedger();
const {page,results,health,error,busy,status,collapsed,C,nav,execute,ready}=state;
return <div className={'shell '+(collapsed?'collapsed':'')}><aside><div className="brand"><span>▂▅▇</span> Mini-FinLedger<small>Financial Reconciliation</small></div>{pages.map((n,i)=><button key={n} className={page===i?'active':''} onClick={()=>nav(i)}><span>{icons[i]}</span>{n}</button>)}</aside><main><header><button className="plain" onClick={()=>C(!collapsed)}>☰</button><b>Mini-FinLedger</b><span className="spacer"/><Tag>{health}</Tag><span>◉ Finance workspace</span></header><article><div className="heading"><div><h1>{pages[page]}{page===4?' Transactions':''}</h1><p>{['Financial reconciliation overview and latest results.','Upload the Bank Statement and Internal Ledger files.','Review, validate and normalise imported records.','View and analyse matched and unmatched transactions.','Investigate and resolve transactions that could not be automatically matched.','Local connection and reconciliation settings.'][page]}</p></div>{page===0&&<button className="primary greenbtn" onClick={()=>ready?execute():nav(1)} disabled={busy}>▷ Run Reconciliation</button>}</div>{error&&<div role="alert" className="alert">{error}</div>}{busy&&<div role="status" className="notice">Processing request…</div>}
{page===0&&<Dashboard state={state}/>}
{page===1&&<UploadFiles state={state}/>}
{page===2&&<ReviewImportedData state={state}/>}
{page===3&&<ReconciliationResults state={state}/>}
{page===4&&<ReviewUnmatched state={state}/>}
{page===5&&<Settings state={state}/>}
</article></main></div>}
