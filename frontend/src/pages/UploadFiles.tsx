import {type LedgerState} from "../ledger";
import {str} from "../api";
export default function UploadFiles({state}:{state:LedgerState}) {
const {bank,SB,ledger,SL,error,busy,to,uploadState,nav,batch,ready,uploadPanel}=state;
return (<><div className="twocol">{uploadPanel('Bank',bank,SB)}{uploadPanel('Ledger',ledger,SL)}</div><section className="panel"><h2>♧ File Validation</h2><table><thead><tr><th>Validation Item</th><th>Bank Statement</th><th>Internal Ledger</th></tr></thead><tbody>{['File Format','Required Columns','Duplicate Import','Validation Status'].map((label,i)=><tr key={label}><td>{label}</td>{[['Bank',bank],['Ledger',ledger]].map(([s,id])=><td key={s}>{uploadState[String(s)]==='Rejected'?'Rejected — see error':batch(Number(id))?i===0?str(batch(Number(id)),'FileType'):i===1?'Accepted by import API':i===2?'Existing accepted batch':str(batch(Number(id)),'Status'):'Pending'}</td>)}</tr>)}</tbody></table></section><div className="actions"><button className="primary" disabled={!ready||busy} onClick={()=>nav(2)}>Continue to Data Review →</button></div></>);
}
