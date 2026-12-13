import {type LedgerState} from "../ledger";
import {str} from "../api";
export default function UploadFiles({state}:{state:LedgerState}) {
const {bank,SB,ledger,SL,error,busy,to,uploadState,nav,batch,ready,uploadPanel}=state;
return (<>
<div className="twocol">{uploadPanel('Bank',bank,SB)}{uploadPanel('Ledger',ledger,SL)}</div>
<section className="panel"></section><div className="actions"><button className="primary" disabled={!ready||busy} onClick={()=>nav(2)}>Continue to Data Review →</button></div></>);
}
