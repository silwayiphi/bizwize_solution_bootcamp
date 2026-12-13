import {useState} from 'react';
import {type LedgerState,Table,date,money,show} from '../ledger';
import {val,str,type Row} from '../api';
import type {ReactNode} from 'react';
export const financialCols:[string,(r:Row)=>ReactNode][]=[['Transaction Date',r=>date(val(r,'TransactionDate'))],['Customer Number',r=>show(val(r,'CustomerNumber'))],['Invoice ID',r=>show(val(r,'InvoiceID'))],['Amount',r=>money(val(r,'Amount'))],['D/C',r=>show(val(r,'DebitCreditIndicator'))],['Debit Amount',r=>money(val(r,'DebitAmount'))],['Credit Amount',r=>money(val(r,'CreditAmount'))]];
export const unmatchedCols:[string,(r:Row)=>ReactNode][]=[...financialCols,['Source Data',r=>show(val(r,'SourceData'))]];
const matchedCols:[string,(r:Row)=>ReactNode][]=[['MatchID',r=>show(val(r,'MatchID'))],financialCols[0],['Ledger Date',r=>date(val(r,'LedgerDate'))],...financialCols.slice(1),['Date Matched',r=>date(val(r,'DateMatched'))],['Date Difference',r=>show(val(r,'DateDifferenceLabel'))]];
export default function ReconciliationResults({state}:{state:LedgerState}){
 const {run,results,search,F,from,DF,to,DT,nav,exportFile,stats,filter}=state;
 const [tab,setTab]=useState('Matched');
 const rows=results.filter(r=>str(r,'MatchStatus')===tab&&filter(r)&&(!from||date(val(r,'TransactionDate'))>=from)&&(!to||date(val(r,'TransactionDate'))<=to));
 return <>{stats}<div className="actions"><button disabled={!run} onClick={()=>exportFile('csv',tab)}>↓ Export {tab} CSV</button><button disabled={!run} onClick={()=>exportFile('xlsx',tab)}>↓ Export {tab} XLSX</button><button className="primary" onClick={()=>nav(4)}>Review Unmatched</button></div><div className="tabs">{['Matched','Unmatched'].map(s=><button key={s} className={tab===s?'primary':''} onClick={()=>setTab(s)}>{s} ({results.filter(r=>str(r,'MatchStatus')===s).length})</button>)}</div><section className="panel filters"><input placeholder="Search invoice or customer…" value={search} onChange={e=>F(e.target.value)}/><label>From <input type="date" value={from} onChange={e=>DF(e.target.value)}/></label><label>To <input type="date" value={to} onChange={e=>DT(e.target.value)}/></label><button onClick={()=>{F('');DF('');DT('')}}>Clear filters</button></section><section className="panel"><Table key={tab} rows={rows} cols={tab==='Matched'?matchedCols:unmatchedCols}/></section></>;
}
