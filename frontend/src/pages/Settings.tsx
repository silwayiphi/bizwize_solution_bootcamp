import {type LedgerState} from "../ledger";
import {api} from "../api";
export default function Settings({state}:{state:LedgerState}) {
const {run,R,url,U,work,loadB,loadRun,healthCheck}=state;
return (<section className="panel"><h2>API connection</h2><label>Backend URL<input value={url} onChange={e=>U(e.target.value)}/></label><button className="primary" onClick={()=>void work(async()=>{const u=new URL(url);if(!['http:','https:'].includes(u.protocol))throw Error('Use HTTP or HTTPS');localStorage.setItem('fin.api',url.replace(/\/$/,''));await healthCheck();await loadB();if(run)await loadRun(run)})}>Save and test connection</button><h2>Load an existing reconciliation</h2><label>Run ID<input value={run} onChange={e=>R(e.target.value)}/></label><button onClick={()=>void work(async()=>{await loadRun(run);localStorage.setItem('fin.run',run)})}>Load run</button><h2>Matching rules</h2><p>Matching rules are controlled by the backend. This API does not expose rule editing.</p></section>);
}
