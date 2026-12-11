USE MiniFinLedgerDB;
GO

-- Required SQL Server session settings
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- =============================================
-- 1. CREATE IMPORT BATCH
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_CreateImportBatch

    @FileName NVARCHAR(255),
    @FileType VARCHAR(10),
    @SourceType VARCHAR(20),
    @FileHash CHAR(64),
    @FileSizeBytes BIGINT

AS
BEGIN

    SET NOCOUNT ON;

    INSERT INTO dbo.ImportBatches
    (
        FileName,
        FileType,
        SourceType,
        FileHash,
        FileSizeBytes,
        Status
    )
    VALUES
    (
        @FileName,
        @FileType,
        @SourceType,
        @FileHash,
        @FileSizeBytes,
        'Pending'
    );

    SELECT CAST(SCOPE_IDENTITY() AS INT)
        AS ImportBatchId;

END;
GO

PRINT 'usp_CreateImportBatch created successfully.';
GO

-- =============================================
-- 2. CHECK FOR EXISTING IMPORT BATCH
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetImportBatchByHash

    @FileHash CHAR(64),
    @SourceType VARCHAR(20)

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        ImportBatchId,
        FileName,
        FileType,
        SourceType,
        FileHash,
        ImportedAt,
        TotalRecords,
        Status

    FROM dbo.ImportBatches

    WHERE FileHash = @FileHash
      AND SourceType = @SourceType;

END;
GO

PRINT 'usp_GetImportBatchByHash created successfully.';
GO

-- =============================================
-- 3. UPDATE IMPORT BATCH STATUS
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_UpdateImportBatchStatus

    @ImportBatchId INT,
    @Status VARCHAR(20),
    @TotalRecords INT,
    @ValidRecords INT,
    @InvalidRecords INT,
    @ErrorMessage NVARCHAR(1000) = NULL

AS
BEGIN

    SET NOCOUNT ON;

    UPDATE dbo.ImportBatches
    SET
        Status = @Status,
        TotalRecords = @TotalRecords,
        ValidRecords = @ValidRecords,
        InvalidRecords = @InvalidRecords,
        ErrorMessage = @ErrorMessage

    WHERE ImportBatchId = @ImportBatchId;

    IF @@ROWCOUNT = 0
    BEGIN
        THROW 50001, 'Import batch not found.', 1;
    END;

END;
GO

PRINT 'usp_UpdateImportBatchStatus created successfully.';
GO

-- =============================================
-- 4. GET IMPORT BATCHES
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetImportBatches

    @SourceType VARCHAR(20) = NULL,
    @Status VARCHAR(20) = NULL

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        ImportBatchId,
        FileName,
        FileType,
        SourceType,
        FileSizeBytes,
        ImportedAt,
        TotalRecords,
        ValidRecords,
        InvalidRecords,
        Status,
        ErrorMessage

    FROM dbo.ImportBatches

    WHERE
        (@SourceType IS NULL OR SourceType = @SourceType)
        AND
        (@Status IS NULL OR Status = @Status)

    ORDER BY ImportedAt DESC, ImportBatchId DESC;

END;
GO

PRINT 'usp_GetImportBatches created successfully.';
GO

-- =============================================
-- 5. GET BANK TRANSACTIONS
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetBankTransactions

    @ImportBatchId INT,
    @IsValid BIT = NULL

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        BankTransactionId,
        ImportBatchId,

        -- Original attributes
        StatementLineId,
        RawValueDate,
        TransactionType,
        Reference,
        Description,
        RawAmount,

        -- Processed attributes
        ValueDate,
        NormalizedReference,
        Amount,
        CustomerCode,

        -- Validation attributes
        SourceRowNumber,
        IsValid,
        ValidationMessage

    FROM dbo.BankTransactions

    WHERE ImportBatchId = @ImportBatchId
      AND (@IsValid IS NULL OR IsValid = @IsValid)

    ORDER BY SourceRowNumber;

END;
GO

PRINT 'usp_GetBankTransactions created successfully.';
GO

-- =============================================
-- 6. GET LEDGER TRANSACTIONS
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetLedgerTransactions

    @ImportBatchId INT,
    @IsValid BIT = NULL

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        LedgerTransactionId,
        ImportBatchId,

        -- Original attributes
        LedgerEntryId,
        RawPostingDate,
        InvoiceRef,
        CustomerCode,
        Narration,
        RawAmount,
        DrCr,

        -- Processed attributes
        PostingDate,
        NormalizedReference,
        NormalizedCustomerCode,
        Amount,

        -- Validation attributes
        SourceRowNumber,
        IsValid,
        ValidationMessage

    FROM dbo.LedgerTransactions

    WHERE ImportBatchId = @ImportBatchId
      AND (@IsValid IS NULL OR IsValid = @IsValid)

    ORDER BY SourceRowNumber;

END;
GO

PRINT 'usp_GetLedgerTransactions created successfully.';
GO

-- =============================================
-- 7. GET RECONCILIATION RESULTS
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetReconciliationResults

    @ReconciliationRunId UNIQUEIDENTIFIER,
    @MatchStatus VARCHAR(20) = NULL

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        r.ReconciliationMatchId,
        r.ReconciliationRunId,

        -- Bank transaction details
        b.BankTransactionId,
        b.StatementLineId,
        b.Reference AS BankReference,
        b.ValueDate,
        b.Amount AS BankAmount,
        b.CustomerCode AS BankCustomerCode,

        -- Ledger transaction details
        l.LedgerTransactionId,
        l.LedgerEntryId,
        l.InvoiceRef AS LedgerReference,
        l.PostingDate,
        l.Amount AS LedgerAmount,
        l.NormalizedCustomerCode AS LedgerCustomerCode,

        -- Reconciliation details
        r.MatchStatus,
        r.MatchRule,
        r.AmountDifference,
        r.DateDifference,
        r.UnmatchedReason,
        r.ReconciledAt,

        -- Review details
        r.ReviewStatus,
        r.ReviewNotes,
        r.ReviewedAt

    FROM dbo.ReconciliationMatches r

    LEFT JOIN dbo.BankTransactions b
        ON r.BankTransactionId = b.BankTransactionId

    LEFT JOIN dbo.LedgerTransactions l
        ON r.LedgerTransactionId = l.LedgerTransactionId

    WHERE r.ReconciliationRunId = @ReconciliationRunId

      AND (
          @MatchStatus IS NULL
          OR r.MatchStatus = @MatchStatus
      )

    ORDER BY r.ReconciliationMatchId;

END;
GO

PRINT 'usp_GetReconciliationResults created successfully.';
GO

-- =============================================
-- 8. GET UNMATCHED TRANSACTIONS
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetUnmatchedTransactions

    @ReconciliationRunId UNIQUEIDENTIFIER,
    @ReviewStatus VARCHAR(20) = NULL

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        r.ReconciliationMatchId,
        r.ReconciliationRunId,

        CASE
            WHEN r.BankTransactionId IS NOT NULL
                THEN 'Bank'
            ELSE 'Ledger'
        END AS SourceType,

        r.BankTransactionId,
        r.LedgerTransactionId,

        COALESCE(
            b.StatementLineId,
            l.LedgerEntryId
        ) AS TransactionIdentifier,

        COALESCE(
            b.Reference,
            l.InvoiceRef
        ) AS Reference,

        COALESCE(
            b.Amount,
            l.Amount
        ) AS Amount,

        COALESCE(
            b.RawAmount,
            l.RawAmount
        ) AS RawAmount,

        COALESCE(
            b.ValueDate,
            l.PostingDate
        ) AS TransactionDate,

        COALESCE(
            b.RawValueDate,
            l.RawPostingDate
        ) AS RawTransactionDate,

        COALESCE(
            b.ValidationMessage,
            l.ValidationMessage
        ) AS ValidationMessage,

        r.UnmatchedReason,
        r.ReviewStatus,
        r.ReviewNotes,
        r.ReviewedAt,
        r.ReconciledAt

    FROM dbo.ReconciliationMatches r

    LEFT JOIN dbo.BankTransactions b
        ON r.BankTransactionId = b.BankTransactionId

    LEFT JOIN dbo.LedgerTransactions l
        ON r.LedgerTransactionId = l.LedgerTransactionId

    WHERE r.ReconciliationRunId = @ReconciliationRunId

      AND r.MatchStatus = 'Unmatched'

      AND (
          @ReviewStatus IS NULL
          OR r.ReviewStatus = @ReviewStatus
      )

    ORDER BY r.ReconciliationMatchId;

END;
GO

PRINT 'usp_GetUnmatchedTransactions created successfully.';
GO

-- =============================================
-- 9. UPDATE EXCEPTION REVIEW
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_UpdateExceptionReview

    @ReconciliationMatchId INT,
    @ReviewStatus VARCHAR(20),
    @ReviewNotes NVARCHAR(1000) = NULL

AS
BEGIN

    SET NOCOUNT ON;

    IF @ReviewStatus IS NULL
       OR @ReviewStatus NOT IN (
           'Pending',
           'InReview',
           'Resolved'
       )
    BEGIN
        THROW 50002, 'Invalid review status.', 1;
    END;

    IF @ReviewStatus = 'Resolved'
       AND NULLIF(LTRIM(RTRIM(@ReviewNotes)), '') IS NULL
    BEGIN
        THROW 50003, 'Resolution notes are required.', 1;
    END;

    UPDATE dbo.ReconciliationMatches

    SET
        ReviewStatus = @ReviewStatus,
        ReviewNotes = @ReviewNotes,
        ReviewedAt = SYSUTCDATETIME()

    WHERE ReconciliationMatchId = @ReconciliationMatchId

      AND MatchStatus = 'Unmatched';

    IF @@ROWCOUNT = 0
    BEGIN
        THROW 50004, 'Unmatched transaction not found.', 1;
    END;

END;
GO

PRINT 'usp_UpdateExceptionReview created successfully.';
GO

-- =============================================
-- 10. GET RECONCILIATION SUMMARY
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_GetReconciliationSummary

    @ReconciliationRunId UNIQUEIDENTIFIER

AS
BEGIN

    SET NOCOUNT ON;

    SELECT
        @ReconciliationRunId AS ReconciliationRunId,

        COUNT(*) AS TotalResults,

        COUNT(BankTransactionId) AS TotalBankTransactions,

        COUNT(LedgerTransactionId) AS TotalLedgerTransactions,

        COUNT(BankTransactionId)
            + COUNT(LedgerTransactionId)
            AS TotalTransactions,

        COUNT(
            CASE WHEN MatchStatus = 'Matched'
                THEN 1 END
        ) AS MatchedPairs,

        COUNT(
            CASE WHEN MatchStatus = 'Matched'
                THEN 1 END
        ) * 2 AS MatchedTransactions,

        COUNT(
            CASE WHEN MatchStatus = 'Unmatched'
                THEN 1 END
        ) AS UnmatchedTransactions,

        COUNT(
            CASE
                WHEN MatchStatus = 'Unmatched'
                AND BankTransactionId IS NOT NULL
                THEN 1
            END
        ) AS UnmatchedBankTransactions,

        COUNT(
            CASE
                WHEN MatchStatus = 'Unmatched'
                AND LedgerTransactionId IS NOT NULL
                THEN 1
            END
        ) AS UnmatchedLedgerTransactions,

        COUNT(
            CASE
                WHEN MatchStatus = 'Unmatched'
                AND ReviewStatus = 'Resolved'
                THEN 1
            END
        ) AS ResolvedExceptions,

        COUNT(
            CASE
                WHEN MatchStatus = 'Unmatched'
                AND ReviewStatus <> 'Resolved'
                THEN 1
            END
        ) AS OutstandingExceptions,

        CAST(
            200.0 * COUNT(
                CASE WHEN MatchStatus = 'Matched'
                    THEN 1 END
            )
            / NULLIF(
                COUNT(BankTransactionId)
                + COUNT(LedgerTransactionId),
                0
            )
            AS DECIMAL(5,2)
        ) AS MatchRate

    FROM dbo.ReconciliationMatches

    WHERE ReconciliationRunId = @ReconciliationRunId;

END;
GO

PRINT 'usp_GetReconciliationSummary created successfully.';
GO