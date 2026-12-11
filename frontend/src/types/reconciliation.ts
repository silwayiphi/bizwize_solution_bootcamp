export type ReconciliationStep = 1 | 2 | 3;

export interface UploadedSourceFile {
  file: File;
  name: string;
  transactionCount: number;
  dateRange: string;
  currency: string;
  validated: boolean;
}

export type MatchStatus = 'auto-matched' | 'needs-review' | 'unmatched';

export interface ReconciliationResultRow {
  id: string;
  date: string;
  bankDescription: string;
  bankReference: string;
  amount: number;
  currency: string;
  ledgerReference: string | null;
  matchReason: string;
  status: MatchStatus;
  actionType: 'view' | 'review';
}

export interface ReconciliationRunSummary {
  runId: string;
  dateRange: string;
  currency: string;
  ruleSetName: string;
  totalBankTransactions: number;
  autoMatchedCount: number;
  needsReviewCount: number;
  unmatchedCount: number;
  rows: ReconciliationResultRow[];
}