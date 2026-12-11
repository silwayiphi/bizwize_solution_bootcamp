import { useState } from 'react';
import { type NavKey, Sidebar } from './components/Sidebar';
import { TopBar } from './components/TopBar';
import { WorkflowStepper } from './components/WorkflowStepper';
import { UploadSourceFilesPage } from './pages/UploadSourceFilesPage';
import { ReviewMatchResultsPage } from './pages/ReviewMatchResultsPage';
import {
  type ReconciliationRunSummary,
  type ReconciliationStep,
  type UploadedSourceFile,
} from './types/reconciliation';
import './styles/tokens.css';
import './styles/layout.css';
import './styles/results-page.css';

// Pre-seeded bank file to match your Step 1 visual preview; set to null for an empty initial state
const INITIAL_BANK_FILE: UploadedSourceFile = {
  file: new File([''], 'bank_statement_apr_2026.csv', { type: 'text/csv' }),
  name: 'bank_statement_apr_2026.csv',
  transactionCount: 1284,
  dateRange: 'Apr 1–30, 2026',
  currency: 'ZAR',
  validated: true,
};

const SAMPLE_RUN_RESULTS: ReconciliationRunSummary = {
  runId: 'REC-042',
  dateRange: 'Apr 1–30, 2026',
  currency: 'ZAR',
  ruleSetName: 'Standard reconciliation',
  totalBankTransactions: 1284,
  autoMatchedCount: 1226,
  needsReviewCount: 38,
  unmatchedCount: 20,
  rows: [
    {
      id: '1',
      date: 'Apr 28, 2026',
      bankDescription: 'Atlas Hosting',
      bankReference: 'BK-08214',
      amount: -189.0,
      currency: 'ZAR',
      ledgerReference: 'GL-02715',
      matchReason: 'Exact reference + amount',
      status: 'auto-matched',
      actionType: 'view',
    },
    {
      id: '2',
      date: 'Apr 27, 2026',
      bankDescription: 'Wire fee',
      bankReference: 'BK-08188',
      amount: -35.0,
      currency: 'ZAR',
      ledgerReference: null,
      matchReason: 'No eligible ledger entry',
      status: 'unmatched',
      actionType: 'view',
    },
    {
      id: '3',
      date: 'Apr 27, 2026',
      bankDescription: 'Ariola',
      bankReference: 'BK-08171',
      amount: -35.0,
      currency: 'ZAR',
      ledgerReference: null,
      matchReason: 'No eligible ledger entry',
      status: 'unmatched',
      actionType: 'view',
    },
    {
      id: '4',
      date: 'Apr 27, 2026',
      bankDescription: 'Summit Retail',
      bankReference: 'BK-08184',
      amount: 8620.0,
      currency: 'ZAR',
      ledgerReference: 'GL-02691',
      matchReason: 'Exact reference + amount',
      status: 'auto-matched',
      actionType: 'view',
    },
    {
      id: '5',
      date: 'Apr 24, 2026',
      bankDescription: 'Beacon Freight',
      bankReference: 'BK-08137',
      amount: -760.0,
      currency: 'ZAR',
      ledgerReference: 'GL-02647',
      matchReason: 'Posted 1 day later',
      status: 'auto-matched',
      actionType: 'review',
    },
  ],
};

export function App() {
  const [activeNav, setActiveNav] = useState<NavKey>('reconciliations');
  const [currentStep, setCurrentStep] = useState<ReconciliationStep>(1);
  const [bankFile, setBankFile] = useState<UploadedSourceFile | null>(INITIAL_BANK_FILE);
  const [ledgerFile, setLedgerFile] = useState<UploadedSourceFile | null>(null);

  const handleStartMatching = () => {
    setCurrentStep(2);
    setTimeout(() => {
      setCurrentStep(3);
    }, 600);
  };

  const handleResetRun = () => {
    setLedgerFile(null);
    setCurrentStep(1);
  };

  return (
    <div className="app-shell">
      <Sidebar activeNav={activeNav} onSelectNav={setActiveNav} />

      <div className="main-wrapper">
        <TopBar
          parentLabel="Reconciliations"
          currentLabel={currentStep === 3 ? `Run ${SAMPLE_RUN_RESULTS.runId}` : 'New reconciliation'}
        />

        <main className="page-container">
          {currentStep === 1 && (
            <UploadSourceFilesPage
              bankFile={bankFile}
              ledgerFile={ledgerFile}
              onBankFileChange={setBankFile}
              onLedgerFileChange={setLedgerFile}
              onStartMatching={handleStartMatching}
            />
          )}

          {currentStep === 2 && (
            <section>
              <p className="page-eyebrow">Reconciliation workflow</p>
              <h1 className="page-title">Running automatic matching</h1>
              <p className="page-description">
                Validating records and applying predefined reconciliation rules.
              </p>

              <WorkflowStepper currentStep={2} />

              <div className="processing-card">
                <div className="spinner-ring" aria-hidden="true" />
                <p className="cell-primary">Matching bank statement against internal ledger...</p>
                <p className="cell-secondary">This takes just a moment.</p>
              </div>
            </section>
          )}

          {currentStep === 3 && (
            <ReviewMatchResultsPage
              summary={SAMPLE_RUN_RESULTS}
              onStartNewRun={handleResetRun}
            />
          )}
        </main>
      </div>
    </div>
  );
}

export default App;