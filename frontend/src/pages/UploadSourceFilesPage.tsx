import React, { useRef, useState } from 'react';
import { type UploadedSourceFile } from '../types/reconciliation';
import { WorkflowStepper } from '../components/WorkflowStepper';
import '../styles/upload-page.css';

interface UploadSourceFilesPageProps {
  bankFile: UploadedSourceFile | null;
  ledgerFile: UploadedSourceFile | null;
  onBankFileChange: (file: UploadedSourceFile | null) => void;
  onLedgerFileChange: (file: UploadedSourceFile | null) => void;
  onStartMatching: () => void;
}

const ACCEPTED_EXTENSIONS = ['.csv', '.xlsx'];
const MAX_FILE_BYTES = 25 * 1024 * 1024; // 25 MB

function validateAndSummarizeFile(file: File): { data?: UploadedSourceFile; error?: string } {
  const lowerName = file.name.toLowerCase();
  const hasValidExt = ACCEPTED_EXTENSIONS.some((ext) => lowerName.endsWith(ext));

  if (!hasValidExt) {
    return { error: 'Unsupported format. Please upload a CSV or XLSX file.' };
  }

  if (file.size > MAX_FILE_BYTES) {
    return { error: 'File exceeds the 25 MB size limit.' };
  }

  // Placeholder metadata summary until parsed by backend/client parser
  return {
    data: {
      file,
      name: file.name,
      transactionCount: 1264,
      dateRange: 'Apr 1–30, 2026',
      currency: 'ZAR',
      validated: true,
    },
  };
}

export const UploadSourceFilesPage: React.FC<UploadSourceFilesPageProps> = ({
  bankFile,
  ledgerFile,
  onBankFileChange,
  onLedgerFileChange,
  onStartMatching,
}) => {
  const bankInputRef = useRef<HTMLInputElement | null>(null);
  const ledgerInputRef = useRef<HTMLInputElement | null>(null);

  const [bankError, setBankError] = useState<string | null>(null);
  const [ledgerError, setLedgerError] = useState<string | null>(null);
  const [isDraggingLedger, setIsDraggingLedger] = useState(false);

  const handleBankSelect = (file?: File) => {
    if (!file) return;
    const result = validateAndSummarizeFile(file);
    if (result.error) {
      setBankError(result.error);
      return;
    }
    setBankError(null);
    onBankFileChange(result.data!);
  };

  const handleLedgerSelect = (file?: File) => {
    if (!file) return;
    const result = validateAndSummarizeFile(file);
    if (result.error) {
      setLedgerError(result.error);
      return;
    }
    setLedgerError(null);
    onLedgerFileChange(result.data!);
  };

  const handleLedgerDrop = (e: React.DragEvent<HTMLDivElement>) => {
    e.preventDefault();
    setIsDraggingLedger(false);
    const droppedFile = e.dataTransfer.files?.[0];
    handleLedgerSelect(droppedFile);
  };

  const canContinue = Boolean(bankFile?.validated && ledgerFile?.validated);

  return (
    <section>
      <p className="page-eyebrow">Reconciliation workflow</p>
      <h1 className="page-title">Upload source files</h1>
      <p className="page-description">
        Bring your bank statement and internal ledger into one reconciliation run.
      </p>

      <WorkflowStepper currentStep={1} />

      <div className="upload-grid">
        {/* Left Column: File Upload Cards */}
        <div className="upload-cards-column">
          {/* Card 1: Bank Statement */}
          <div className="card">
            <div className="source-card-header">
              <div className="source-card-identity">
                <div className="source-icon-box teal" aria-hidden="true">
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                    <path d="M3 21h18" />
                    <path d="M3 10h18" />
                    <path d="M5 6l7-3 7 3" />
                    <path d="M4 10v11" />
                    <path d="M20 10v11" />
                    <path d="M8 14v3" />
                    <path d="M12 14v3" />
                    <path d="M16 14v3" />
                  </svg>
                </div>
                <div>
                  <h2 className="source-card-title">Bank statement</h2>
                  <p className="source-card-subtitle">Upload the transactions posted by your bank.</p>
                </div>
              </div>

              {bankFile?.validated && (
                <span className="validated-badge">
                  <span>&#10003;</span> Validated
                </span>
              )}
            </div>

            <input
              ref={bankInputRef}
              type="file"
              accept=".csv,.xlsx"
              hidden
              onChange={(e) => handleBankSelect(e.target.files?.[0])}
            />

            {bankFile ? (
              <div className="uploaded-file-box">
                <div className="file-info-left">
                  <span className="file-doc-icon" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                      <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                      <polyline points="14 2 14 8 20 8" />
                      <line x1="16" y1="13" x2="8" y2="13" />
                      <line x1="16" y1="17" x2="8" y2="17" />
                    </svg>
                  </span>
                  <div>
                    <p className="file-name">{bankFile.name}</p>
                    <p className="file-meta">
                      {bankFile.transactionCount.toLocaleString()} transactions &middot; {bankFile.dateRange} &middot;{' '}
                      {bankFile.currency}
                    </p>
                  </div>
                </div>

                <button
                  type="button"
                  className="btn-secondary"
                  onClick={() => bankInputRef.current?.click()}
                >
                  Replace file
                </button>
              </div>
            ) : (
              <div className="dropzone">
                <div className="dropzone-left">
                  <div className="dropzone-upload-icon" aria-hidden="true">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                      <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
                      <polyline points="17 8 12 3 7 8" />
                      <line x1="12" y1="3" x2="12" y2="15" />
                    </svg>
                  </div>
                  <div>
                    <p className="dropzone-title">Drag and drop your bank statement here</p>
                    <p className="dropzone-hint">CSV or XLSX &middot; Up to 25 MB</p>
                  </div>
                </div>
                <button
                  type="button"
                  className="btn-secondary"
                  onClick={() => bankInputRef.current?.click()}
                >
                  Browse files
                </button>
              </div>
            )}

            {bankError && <p className="file-error">{bankError}</p>}
          </div>

          {/* Card 2: Internal Ledger */}
          <div className="card">
            <div className="source-card-header">
              <div className="source-card-identity">
                <div className="source-icon-box slate" aria-hidden="true">
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                    <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                    <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                  </svg>
                </div>
                <div>
                  <h2 className="source-card-title">Internal ledger</h2>
                  <p className="source-card-subtitle">Upload the transactions recorded in your accounting system.</p>
                </div>
              </div>

              {ledgerFile?.validated && (
                <span className="validated-badge">
                  <span>&#10003;</span> Validated
                </span>
              )}
            </div>

            <input
              ref={ledgerInputRef}
              type="file"
              accept=".csv,.xlsx"
              hidden
              onChange={(e) => handleLedgerSelect(e.target.files?.[0])}
            />

            {ledgerFile ? (
              <div className="uploaded-file-box">
                <div className="file-info-left">
                  <span className="file-doc-icon" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                      <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                      <polyline points="14 2 14 8 20 8" />
                    </svg>
                  </span>
                  <div>
                    <p className="file-name">{ledgerFile.name}</p>
                    <p className="file-meta">
                      {ledgerFile.transactionCount.toLocaleString()} transactions &middot; {ledgerFile.dateRange} &middot;{' '}
                      {ledgerFile.currency}
                    </p>
                  </div>
                </div>

                <button
                  type="button"
                  className="btn-secondary"
                  onClick={() => ledgerInputRef.current?.click()}
                >
                  Replace file
                </button>
              </div>
            ) : (
              <div
                className={`dropzone ${isDraggingLedger ? 'dragging' : ''}`}
                onDragOver={(e) => {
                  e.preventDefault();
                  setIsDraggingLedger(true);
                }}
                onDragLeave={() => setIsDraggingLedger(false)}
                onDrop={handleLedgerDrop}
              >
                <div className="dropzone-left">
                  <div className="dropzone-upload-icon" aria-hidden="true">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                      <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
                      <polyline points="17 8 12 3 7 8" />
                      <line x1="12" y1="3" x2="12" y2="15" />
                    </svg>
                  </div>
                  <div>
                    <p className="dropzone-title">Drag and drop your ledger here</p>
                    <p className="dropzone-hint">CSV or XLSX &middot; Up to 25 MB</p>
                  </div>
                </div>

                <button
                  type="button"
                  className="btn-secondary"
                  onClick={() => ledgerInputRef.current?.click()}
                >
                  Browse files
                </button>
              </div>
            )}

            {ledgerError && <p className="file-error">{ledgerError}</p>}
          </div>
        </div>

        {/* Right Column: Before You Upload */}
        <div>
          <aside className="card">
            <p className="checklist-eyebrow">Before you upload</p>
            <h2 className="checklist-title">Check your files</h2>

            <ul className="checklist-items">
              <li className="checklist-item">
                <span className="checklist-check">&#10003;</span>
                <div>
                  <p className="checklist-item-title">Use the same period</p>
                  <p className="checklist-item-desc">
                    Both files should cover the dates you want to reconcile.
                  </p>
                </div>
              </li>

              <li className="checklist-item">
                <span className="checklist-check">&#10003;</span>
                <div>
                  <p className="checklist-item-title">Include key fields</p>
                  <p className="checklist-item-desc">
                    Each file needs a transaction date and amount. A reference helps with exact matches.
                  </p>
                </div>
              </li>

              <li className="checklist-item">
                <span className="checklist-check">&#10003;</span>
                <div>
                  <p className="checklist-item-title">Use one currency per run</p>
                  <p className="checklist-item-desc">
                    Both files should use the same currency.
                  </p>
                </div>
              </li>
            </ul>
          </aside>

          <div className="privacy-callout">
            <span className="privacy-lock" aria-hidden="true">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
                <path d="M7 11V7a5 5 0 0 1 10 0v4" />
              </svg>
            </span>
            <span>Reconciliation reads your files without changing the originals.</span>
          </div>
        </div>
      </div>

      {/* Bottom Action Bar */}
      <footer className="action-footer">
        <p className="footer-status-text">
          {canContinue
            ? 'Both source files are validated and ready.'
            : 'Upload both files to continue.'}
        </p>

        <button
          type="button"
          className="btn-primary"
          disabled={!canContinue}
          onClick={onStartMatching}
        >
          <span>Start matching</span>
          <span aria-hidden="true">&rarr;</span>
        </button>
      </footer>
    </section>
  );
};