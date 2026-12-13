import {type LedgerState ,Table} from "../ledger";
export default function Dashboard({state}:{state:LedgerState}) {
const {run,results,to,selected,nav,stats,resultCols}=state;
return (<>{stats}<section className="panel"><h2>▤ Recent Reconciliation Results</h2><p>{run?'Run: '+run:'No reconciliation selected. Upload files to begin.'}</p><Table rows={results.slice(0,10)} cols={resultCols}/><button onClick={()=>nav(3)}>View all results →</button></section></>);
}
