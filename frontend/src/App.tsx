import { useState } from 'react';
import { type NavKey, Sidebar } from './components/Sidebar';
import { TopBar } from './components/TopBar';
import { UploadSourceFilesPage } from './pages/UploadSourceFilesPage';
import { type UploadedSourceFile } from './types/reconciliation';
import './styles/tokens.css';
import './styles/layout.css';

// Pre-seeded bank file to match your Step 1 visual preview; set to null for an empty initial state
const INITIAL_BANK_FILE: UploadedSourceFile = {
  file: new File([''], 'bank_statement_apr_2026.csv', { type: 'text/csv' }),
  name: 'bank_statement_apr_2026.csv',
  transactionCount: 1284,
  dateRange: 'Apr 1–30, 2026',
  currency: 'ZAR',
  validated: true,
};

export function App() {
  const [activeNav, setActiveNav] = useState<NavKey>('reconciliations');
  const [bankFile, setBankFile] = useState<UploadedSourceFile | null>(INITIAL_BANK_FILE);
  const [ledgerFile, setLedgerFile] = useState<UploadedSourceFile | null>(null);

  const handleStartMatching = () => {
    // Next page (Step 2: Configure matching rules) will wire in here
    console.log('Proceeding to Step 2 with:', { bankFile, ledgerFile });
  };

  return (
    <div className="app-shell">
      <Sidebar activeNav={activeNav} onSelectNav={setActiveNav} />

      <div className="main-wrapper">
        <TopBar parentLabel="Reconciliations" currentLabel="New reconciliation" />

        <main className="page-container">
          <UploadSourceFilesPage
            bankFile={bankFile}
            ledgerFile={ledgerFile}
            onBankFileChange={setBankFile}
            onLedgerFileChange={setLedgerFile}
            onStartMatching={handleStartMatching}
          />
        </main>
      </div>
    </div>
  );
}

export default App;