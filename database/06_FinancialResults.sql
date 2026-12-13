USE MiniFinLedgerDB;
GO
CREATE OR ALTER VIEW dbo.vw_FinancialResults AS
SELECT r.ReconciliationMatchId, r.ReconciliationRunId, r.MatchStatus,
 r.ReconciliationMatchId AS MatchID,
 COALESCE(b.ValueDate,l.PostingDate) AS TransactionDate,
 l.PostingDate AS LedgerDate,
 COALESCE(l.NormalizedCustomerCode,b.CustomerCode) AS CustomerNumber,
 COALESCE(l.NormalizedReference,b.NormalizedReference) AS InvoiceID,
 ABS(COALESCE(l.Amount,b.Amount)) AS Amount,
 d.Direction AS DebitCreditIndicator,
 CASE WHEN d.Direction='D' THEN ABS(COALESCE(l.Amount,b.Amount)) WHEN d.Direction='C' AND COALESCE(l.Amount,b.Amount) IS NOT NULL THEN CONVERT(decimal(18,2),0) END AS DebitAmount,
 CASE WHEN d.Direction='C' THEN ABS(COALESCE(l.Amount,b.Amount)) WHEN d.Direction='D' AND COALESCE(l.Amount,b.Amount) IS NOT NULL THEN CONVERT(decimal(18,2),0) END AS CreditAmount,
 CASE WHEN r.MatchStatus='Matched' THEN r.ReconciledAt END AS DateMatched,
 r.DateDifference,
 CASE WHEN r.DateDifference=0 THEN 'Same Date' WHEN r.DateDifference=1 THEN '1 Day' WHEN r.DateDifference IS NOT NULL THEN CONCAT(r.DateDifference,' Days') END AS DateDifferenceLabel,
 CASE WHEN r.MatchStatus='Unmatched' THEN CASE WHEN b.BankTransactionId IS NOT NULL THEN 'Bank' ELSE 'Ledger' END END AS SourceData,
 r.UnmatchedReason,r.ReviewStatus,r.ReviewNotes,r.ReviewedAt,
 b.ValueDate,b.Amount AS BankAmount,b.Reference AS BankReference,l.PostingDate,l.Amount AS LedgerAmount,l.InvoiceRef AS LedgerReference,r.MatchRule,
 COALESCE(b.StatementLineId,l.LedgerEntryId) AS TransactionIdentifier,
 COALESCE(b.Reference,l.InvoiceRef) AS Reference,
 COALESCE(b.RawAmount,l.RawAmount) AS RawAmount,
 COALESCE(b.RawValueDate,l.RawPostingDate) AS RawTransactionDate,
 COALESCE(b.ValidationMessage,l.ValidationMessage) AS ValidationMessage,
 CASE WHEN b.BankTransactionId IS NOT NULL THEN 'Bank' ELSE 'Ledger' END AS SourceType
FROM dbo.ReconciliationMatches r
LEFT JOIN dbo.BankTransactions b ON b.BankTransactionId=r.BankTransactionId
LEFT JOIN dbo.LedgerTransactions l ON l.LedgerTransactionId=r.LedgerTransactionId
CROSS APPLY (VALUES (CASE WHEN l.LedgerTransactionId IS NOT NULL THEN CASE WHEN UPPER(LTRIM(RTRIM(l.DrCr))) IN ('D','C') THEN UPPER(LTRIM(RTRIM(l.DrCr))) END
 WHEN b.Amount>0 THEN 'C' WHEN b.Amount<0 THEN 'D' END)) d(Direction);
GO
CREATE OR ALTER PROCEDURE dbo.usp_GetFinancialResults @ReconciliationRunId uniqueidentifier, @MatchStatus varchar(20)=NULL AS
BEGIN
 SET NOCOUNT ON;
 SELECT * FROM dbo.vw_FinancialResults WHERE ReconciliationRunId=@ReconciliationRunId AND (@MatchStatus IS NULL OR MatchStatus=@MatchStatus) ORDER BY ReconciliationMatchId;
END;
GO
