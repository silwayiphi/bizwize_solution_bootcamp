export type ReconciliationStep = 1 | 2 | 3;

export interface UploadedSourceFile {
  file: File;
  name: string;
  transactionCount: number;
  dateRange: string;
  currency: string;
  validated: boolean;
}