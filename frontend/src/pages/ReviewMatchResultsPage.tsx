import React, { useMemo, useState } from 'react';
import { type MatchStatus, type ReconciliationRunSummary } from '../types/reconciliation';
import { WorkflowStepper } from '../components/WorkflowStepper';
import '../styles/results-page.css';

interface ReviewMatchResultsPageProps {
  summary: ReconciliationRunSummary;
  onStartNewRun: () => void;
}

type FilterTab = 'all' | MatchStatus;

const PAGE_SIZE = 5;

function formatSignedAmount(amount: number): string {
  const absFormatted = Math.abs(amount).toLocaleString('en-US', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
  return amount > 0 ? `+${absFormatted}` : `-${absFormatted}`;
}

export const ReviewMatchResultsPage: React.FC<ReviewMatchResultsPageProps> = ({
  summary,
}) => {
  const [activeFilter, setActiveFilter] = useState<FilterTab>('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [currentPage, setCurrentPage] = useState(1);

  const filteredRows = useMemo(() => {
    const query = searchQuery.trim().toLowerCase();

    return summary.rows.filter((row) => {
      const matchesTab = activeFilter === 'all' || row.status === activeFilter;
      if (!matchesTab) return false;

      if (!query) return true;
      return (
        row.bankDescription.toLowerCase().includes(query) ||
        row.bankReference.toLowerCase().includes(query) ||
        (row.ledgerReference && row.ledgerReference.toLowerCase().includes(query)) ||
        row.matchReason.toLowerCase().includes(query)
      );
    });
  }, [summary.rows, activeFilter, searchQuery]);

  const totalFiltered = filteredRows.length;
  const totalPages = Math.max(1, Math.ceil(totalFiltered / PAGE_SIZE));
  const safePage = Math.min(currentPage, totalPages);

  const paginatedRows = useMemo(() => {
    const startIdx = (safePage - 1) * PAGE_SIZE;
    return filteredRows.slice(startIdx, startIdx + PAGE_SIZE);
  }, [filteredRows, safePage]);

  const autoMatchedPercent = (
    (summary.autoMatchedCount / Math.max(1, summary.totalBankTransactions)) *
    100
  ).toFixed(1);

  const handleFilterChange = (tab: FilterTab) => {
    setActiveFilter(tab);
    setCurrentPage(1);
  };

  const handleSearchChange = (value: string) => {
    setSearchQuery(value);
    setCurrentPage(1);
  };

  const handleExportCsv = () => {
    const headers = [
      'Date',
      'Bank Description',
      'Bank Reference',
      'Amount',
      'Currency',
      'Ledger Candidate',
      'Match Rule / Reason',
      'Status',
    ];

    const csvLines = [
      headers.join(','),
      ...filteredRows.map((row) =>
        [
          `"${row.date}"`,
          `"${row.bankDescription}"`,
          `"${row.bankReference}"`,
          row.amount.toFixed(2),
          row.currency,
          `"${row.ledgerReference ?? 'No candidate'}"`,
          `"${row.matchReason}"`,
          `"${row.status}"`,
        ].join(',')
      ),
    ];

    const blob = new Blob([csvLines.join('\n')], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.setAttribute('download', `${summary.runId.toLowerCase()}_reconciliation_results.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  };

  const renderStatusPill = (status: MatchStatus) => {
    if (status === 'auto-matched') {
      return <span className="status-pill auto-matched">&#10003; Auto-matched</span>;
    }
    if (status === 'needs-review') {
      return <span className="status-pill needs-review">&#9679; Needs review</span>;
    }
    return <span className="status-pill unmatched">&minus; Unmatched</span>;
  };

  const showingFrom = totalFiltered === 0 ? 0 : (safePage - 1) * PAGE_SIZE + 1;
  const showingTo = Math.min(safePage * PAGE_SIZE, totalFiltered);

  return (
    <section>
      <div className="results-header-row">
        <div>
          <p className="page-eyebrow">Reconciliation run / {summary.runId}</p>
          <h1 className="page-title">Review match results</h1>
          <p className="page-description">
            Review exceptions and export the reconciliation output.
          </p>
        </div>

        <button type="button" className="btn-export" onClick={handleExportCsv}>
          <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
            <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
            <polyline points="7 10 12 15 17 10" />
            <line x1="12" y1="15" x2="12" y2="3" />
          </svg>
          <span>Export results</span>
        </button>
      </div>

      <WorkflowStepper currentStep={3} />

      {/* 4 KPI Summary Cards */}
      <div className="kpi-grid">
        <div className="kpi-card">
          <div className="kpi-header">
            <span className="kpi-icon neutral" aria-hidden="true">&#9776;</span>
            <p className="kpi-label">Bank transactions</p>
          </div>
          <p className="kpi-value">{summary.totalBankTransactions.toLocaleString()}</p>
          <p className="kpi-subtext">
            {summary.dateRange} &middot; {summary.currency}
          </p>
        </div>

        <div className="kpi-card">
          <div className="kpi-header">
            <span className="kpi-icon teal" aria-hidden="true">&#10003;</span>
            <p className="kpi-label">Auto-matched</p>
          </div>
          <p className="kpi-value">{summary.autoMatchedCount.toLocaleString()}</p>
          <p className="kpi-subtext">{autoMatchedPercent}% of bank transactions</p>
        </div>

        <div className="kpi-card">
          <div className="kpi-header">
            <span className="kpi-icon amber" aria-hidden="true">&#9716;</span>
            <p className="kpi-label">Needs review</p>
          </div>
          <p className="kpi-value">{summary.needsReviewCount.toLocaleString()}</p>
          <p className="kpi-subtext">Ledger candidates found</p>
        </div>

        <div className="kpi-card">
          <div className="kpi-header">
            <span className="kpi-icon purple" aria-hidden="true">&minus;</span>
            <p className="kpi-label">Unmatched</p>
          </div>
          <p className="kpi-value">{summary.unmatchedCount.toLocaleString()}</p>
          <p className="kpi-subtext">No eligible ledger entry</p>
        </div>
      </div>

      {/* Transaction Results Table Card */}
      <div className="results-card">
        <div className="results-toolbar">
          <div className="results-toolbar-top">
            <div>
              <h2 className="results-table-title">Transaction results</h2>
              <p className="results-table-subtitle">
                Bank-side view &middot; {summary.ruleSetName}
              </p>
            </div>

            <div className="search-box">
              <span className="search-icon" aria-hidden="true">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
                  <circle cx="11" cy="11" r="8" />
                  <line x1="21" y1="21" x2="16.65" y2="16.65" />
                </svg>
              </span>
              <input
                type="search"
                className="search-input"
                placeholder="Search transactions"
                value={searchQuery}
                onChange={(e) => handleSearchChange(e.target.value)}
                aria-label="Search transactions"
              />
            </div>
          </div>

          <div className="filter-tabs" role="tablist" aria-label="Filter transaction results">
            <button
              type="button"
              role="tab"
              aria-selected={activeFilter === 'all'}
              className={`filter-tab ${activeFilter === 'all' ? 'active' : ''}`}
              onClick={() => handleFilterChange('all')}
            >
              <span>All</span>
              <span className="filter-count">{summary.totalBankTransactions.toLocaleString()}</span>
            </button>

            <button
              type="button"
              role="tab"
              aria-selected={activeFilter === 'auto-matched'}
              className={`filter-tab ${activeFilter === 'auto-matched' ? 'active' : ''}`}
              onClick={() => handleFilterChange('auto-matched')}
            >
              <span>Auto-matched</span>
              <span className="filter-count">{summary.autoMatchedCount.toLocaleString()}</span>
            </button>

            <button
              type="button"
              role="tab"
              aria-selected={activeFilter === 'needs-review'}
              className={`filter-tab ${activeFilter === 'needs-review' ? 'active' : ''}`}
              onClick={() => handleFilterChange('needs-review')}
            >
              <span>Needs review</span>
              <span className="filter-count">{summary.needsReviewCount.toLocaleString()}</span>
            </button>

            <button
              type="button"
              role="tab"
              aria-selected={activeFilter === 'unmatched'}
              className={`filter-tab ${activeFilter === 'unmatched' ? 'active' : ''}`}
              onClick={() => handleFilterChange('unmatched')}
            >
              <span>Unmatched</span>
              <span className="filter-count">{summary.unmatchedCount.toLocaleString()}</span>
            </button>
          </div>
        </div>

        <div className="table-scroll">
          {paginatedRows.length === 0 ? (
            <div className="empty-table-state">
              No transactions match the current filter or search query.
            </div>
          ) : (
            <table className="results-table">
              <thead>
                <tr>
                  <th>Date</th>
                  <th>Bank transaction</th>
                  <th>Amount ({summary.currency})</th>
                  <th>Ledger candidate</th>
                  <th>Status</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {paginatedRows.map((row) => (
                  <tr key={row.id}>
                    <td className="cell-date">{row.date}</td>
                    <td>
                      <p className="cell-primary">{row.bankDescription}</p>
                      <p className="cell-secondary">{row.bankReference}</p>
                    </td>
                    <td className={`cell-amount ${row.amount > 0 ? 'positive' : ''}`}>
                      {formatSignedAmount(row.amount)}
                    </td>
                    <td>
                      <p className="cell-primary">{row.ledgerReference ?? 'No candidate'}</p>
                      <p className="cell-secondary">{row.matchReason}</p>
                    </td>
                    <td>{renderStatusPill(row.status)}</td>
                    <td>
                      <button
                        type="button"
                        className="action-link"
                        onClick={() => console.log('Inspect transaction:', row)}
                      >
                        <span>{row.actionType === 'review' ? 'Review' : 'View'}</span>
                        <span aria-hidden="true">&rsaquo;</span>
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>

        <div className="table-footer">
          <p className="pagination-info">
            Showing {showingFrom}&ndash;{showingTo} of{' '}
            {(activeFilter === 'all' && !searchQuery.trim()
              ? summary.totalBankTransactions
              : totalFiltered
            ).toLocaleString()}{' '}
            bank transactions
          </p>

          <div className="pagination-controls">
            <button
              type="button"
              className="btn-page"
              disabled={safePage <= 1}
              onClick={() => setCurrentPage((p) => Math.max(1, p - 1))}
            >
              &lsaquo; Previous
            </button>
            <button
              type="button"
              className="btn-page"
              disabled={safePage >= totalPages}
              onClick={() => setCurrentPage((p) => Math.min(totalPages, p + 1))}
            >
              Next
            </button>
          </div>
        </div>
      </div>
    </section>
  );
};