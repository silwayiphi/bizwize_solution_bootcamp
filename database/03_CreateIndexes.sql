USE MiniFinLedgerDB;
GO



-- Required session settings for filtered indexes
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
-- =============================================
-- 1. IMPORT BATCH INDEXES
-- =============================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_ImportBatches_SourceType_ImportedAt'
    AND object_id = OBJECT_ID('dbo.ImportBatches')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        IX_ImportBatches_SourceType_ImportedAt
    ON dbo.ImportBatches (
        SourceType,
        ImportedAt DESC
    );

    PRINT 'ImportBatches index created.';
END;
GO

-- =============================================
-- 2. BANK TRANSACTION INDEXES
-- =============================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_BankTransactions_Reconciliation'
    AND object_id = OBJECT_ID('dbo.BankTransactions')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        IX_BankTransactions_Reconciliation
    ON dbo.BankTransactions (
        ImportBatchId,
        NormalizedReference,
        Amount,
        ValueDate
    )
    INCLUDE (
        CustomerCode,
        TransactionType
    )
    WHERE IsValid = 1;

    PRINT 'BankTransactions index created.';
END;
GO

-- =============================================
-- 3. LEDGER TRANSACTION INDEXES
-- =============================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_LedgerTransactions_Reconciliation'
    AND object_id = OBJECT_ID('dbo.LedgerTransactions')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        IX_LedgerTransactions_Reconciliation
    ON dbo.LedgerTransactions (
        ImportBatchId,
        NormalizedReference,
        Amount,
        PostingDate
    )
    INCLUDE (
        NormalizedCustomerCode,
        DrCr
    )
    WHERE IsValid = 1;

    PRINT 'LedgerTransactions index created.';
END;
GO

-- =============================================
-- 4. RECONCILIATION INTEGRITY INDEXES
-- =============================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'UX_ReconciliationMatches_Run_Bank'
    AND object_id = OBJECT_ID('dbo.ReconciliationMatches')
)
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX
        UX_ReconciliationMatches_Run_Bank
    ON dbo.ReconciliationMatches (
        ReconciliationRunId,
        BankTransactionId
    )
    WHERE BankTransactionId IS NOT NULL;

    PRINT 'Unique bank reconciliation index created.';
END;
GO


IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'UX_ReconciliationMatches_Run_Ledger'
    AND object_id = OBJECT_ID('dbo.ReconciliationMatches')
)
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX
        UX_ReconciliationMatches_Run_Ledger
    ON dbo.ReconciliationMatches (
        ReconciliationRunId,
        LedgerTransactionId
    )
    WHERE LedgerTransactionId IS NOT NULL;

    PRINT 'Unique ledger reconciliation index created.';
END;
GO

-- =============================================
-- 5. REPORTING AND REVIEW INDEXES
-- =============================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_ReconciliationMatches_Run_Status'
    AND object_id = OBJECT_ID('dbo.ReconciliationMatches')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        IX_ReconciliationMatches_Run_Status
    ON dbo.ReconciliationMatches (
        ReconciliationRunId,
        MatchStatus
    );

    PRINT 'Reconciliation reporting index created.';
END;
GO


IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_ReconciliationMatches_Run_Review'
    AND object_id = OBJECT_ID('dbo.ReconciliationMatches')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        IX_ReconciliationMatches_Run_Review
    ON dbo.ReconciliationMatches (
        ReconciliationRunId,
        ReviewStatus
    )
    WHERE MatchStatus = 'Unmatched';

    PRINT 'Reconciliation review index created.';
END;
GO