USE MiniFinLedgerDB;
GO

-- =============================================
-- TABLE 1: ImportBatches
-- =============================================

IF OBJECT_ID('dbo.ImportBatches', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ImportBatches
    (
        ImportBatchId INT IDENTITY(1,1) PRIMARY KEY,

        FileName NVARCHAR(255) NOT NULL,

        FileType VARCHAR(10) NOT NULL,

        SourceType VARCHAR(20) NOT NULL,

        FileHash CHAR(64) NOT NULL,

        FileSizeBytes BIGINT NOT NULL,

        ImportedAt DATETIME2 NOT NULL
            DEFAULT SYSUTCDATETIME(),

        TotalRecords INT NOT NULL DEFAULT 0,

        ValidRecords INT NOT NULL DEFAULT 0,

        InvalidRecords INT NOT NULL DEFAULT 0,

        Status VARCHAR(20) NOT NULL DEFAULT 'Pending',

        ErrorMessage NVARCHAR(1000) NULL,

        CONSTRAINT UQ_ImportBatches_FileHash
            UNIQUE (SourceType, FileHash),

        CONSTRAINT CK_ImportBatches_FileType
            CHECK (FileType IN ('CSV', 'XLSX')),

        CONSTRAINT CK_ImportBatches_SourceType
            CHECK (SourceType IN ('Bank', 'Ledger')),

        CONSTRAINT CK_ImportBatches_Status
            CHECK (Status IN (
                'Pending',
                'Processing',
                'Completed',
                'Failed'
            )),

        CONSTRAINT CK_ImportBatches_FileSize
            CHECK (FileSizeBytes > 0),

        CONSTRAINT CK_ImportBatches_RecordCounts
            CHECK (
                TotalRecords >= 0
                AND ValidRecords >= 0
                AND InvalidRecords >= 0
                AND ValidRecords + InvalidRecords <= TotalRecords
                AND (
                    Status <> 'Completed'
                    OR ValidRecords + InvalidRecords = TotalRecords
                )
            )
    );

    PRINT 'ImportBatches table created.';
END
ELSE
BEGIN
    PRINT 'ImportBatches table already exists.';
END;
GO


-- =============================================
-- TABLE 2: BankTransactions
-- =============================================

IF OBJECT_ID('dbo.BankTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.BankTransactions
    (
        BankTransactionId INT IDENTITY(1,1) PRIMARY KEY,

        ImportBatchId INT NOT NULL,

        -- Original source attributes
        StatementLineId NVARCHAR(50) NULL,

        RawValueDate NVARCHAR(50) NULL,

        TransactionType NVARCHAR(50) NULL,

        Reference NVARCHAR(100) NULL,

        Description NVARCHAR(500) NULL,

        RawAmount NVARCHAR(50) NULL,

        -- Processed attributes
        ValueDate DATE NULL,

        NormalizedReference NVARCHAR(100) NULL,

        Amount DECIMAL(18,2) NULL,

        CustomerCode NVARCHAR(50) NULL,

        -- Validation and traceability
        SourceRowNumber INT NOT NULL,

        IsValid BIT NOT NULL DEFAULT 0,

        ValidationMessage NVARCHAR(1000) NULL,

        CONSTRAINT FK_BankTransactions_ImportBatches
            FOREIGN KEY (ImportBatchId)
            REFERENCES dbo.ImportBatches(ImportBatchId),

        CONSTRAINT UQ_BankTransactions_SourceRow
            UNIQUE (ImportBatchId, SourceRowNumber),

        CONSTRAINT CK_BankTransactions_SourceRow
            CHECK (SourceRowNumber > 0),

        CONSTRAINT CK_BankTransactions_ValidData
            CHECK (
                IsValid = 0
                OR (
                    ValueDate IS NOT NULL
                    AND Amount IS NOT NULL
                    AND StatementLineId IS NOT NULL
                )
            )
    );

    PRINT 'BankTransactions table created.';
END
ELSE
BEGIN
    PRINT 'BankTransactions table already exists.';
END;
GO

-- =============================================
-- TABLE 3: LedgerTransactions
-- =============================================

IF OBJECT_ID('dbo.LedgerTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LedgerTransactions
    (
        LedgerTransactionId INT IDENTITY(1,1) PRIMARY KEY,

        ImportBatchId INT NOT NULL,

        -- Original source attributes
        LedgerEntryId NVARCHAR(50) NULL,

        RawPostingDate NVARCHAR(50) NULL,

        InvoiceRef NVARCHAR(100) NULL,

        CustomerCode NVARCHAR(50) NULL,

        Narration NVARCHAR(500) NULL,

        RawAmount NVARCHAR(50) NULL,

        DrCr NVARCHAR(20) NULL,

        -- Processed attributes
        PostingDate DATE NULL,

        NormalizedReference NVARCHAR(100) NULL,

        NormalizedCustomerCode NVARCHAR(50) NULL,

        Amount DECIMAL(18,2) NULL,

        -- Validation and traceability
        SourceRowNumber INT NOT NULL,

        IsValid BIT NOT NULL DEFAULT 0,

        ValidationMessage NVARCHAR(1000) NULL,

        CONSTRAINT FK_LedgerTransactions_ImportBatches
            FOREIGN KEY (ImportBatchId)
            REFERENCES dbo.ImportBatches(ImportBatchId),

        CONSTRAINT UQ_LedgerTransactions_SourceRow
            UNIQUE (ImportBatchId, SourceRowNumber),

        CONSTRAINT CK_LedgerTransactions_SourceRow
            CHECK (SourceRowNumber > 0),

        CONSTRAINT CK_LedgerTransactions_ValidData
            CHECK (
                IsValid = 0
                OR (
                    PostingDate IS NOT NULL
                    AND Amount IS NOT NULL
                    AND LedgerEntryId IS NOT NULL
                )
            )
    );

    PRINT 'LedgerTransactions table created.';
END
ELSE
BEGIN
    PRINT 'LedgerTransactions table already exists.';
END;
GO

-- =============================================
-- TABLE 4: ReconciliationMatches
-- =============================================

IF OBJECT_ID('dbo.ReconciliationMatches', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ReconciliationMatches
    (
        ReconciliationMatchId INT IDENTITY(1,1)
            PRIMARY KEY,

        ReconciliationRunId UNIQUEIDENTIFIER NOT NULL,

        -- Transaction relationships
        BankTransactionId INT NULL,

        LedgerTransactionId INT NULL,

        -- Reconciliation results
        MatchStatus VARCHAR(20) NOT NULL,

        MatchRule NVARCHAR(100) NULL,

        AmountDifference DECIMAL(19,2) NULL,

        DateDifference INT NULL,

        UnmatchedReason NVARCHAR(500) NULL,

        ReconciledAt DATETIME2 NOT NULL
            DEFAULT SYSUTCDATETIME(),

        -- Manual review
        ReviewStatus VARCHAR(20) NOT NULL
            DEFAULT 'NotRequired',

        ReviewNotes NVARCHAR(1000) NULL,

        ReviewedAt DATETIME2 NULL,

        -- Foreign key constraints
        CONSTRAINT FK_ReconciliationMatches_Bank
            FOREIGN KEY (BankTransactionId)
            REFERENCES dbo.BankTransactions(BankTransactionId),

        CONSTRAINT FK_ReconciliationMatches_Ledger
            FOREIGN KEY (LedgerTransactionId)
            REFERENCES dbo.LedgerTransactions(LedgerTransactionId),

        -- Validation constraints
        CONSTRAINT CK_ReconciliationMatches_Status
            CHECK (
                MatchStatus IN ('Matched', 'Unmatched')
            ),

        CONSTRAINT CK_ReconciliationMatches_ReviewStatus
            CHECK (
                ReviewStatus IN (
                    'NotRequired',
                    'Pending',
                    'InReview',
                    'Resolved'
                )
            ),

        CONSTRAINT CK_ReconciliationMatches_Transactions
            CHECK (
                BankTransactionId IS NOT NULL
                OR LedgerTransactionId IS NOT NULL
            ),

        CONSTRAINT CK_ReconciliationMatches_Matched
            CHECK (
                MatchStatus <> 'Matched'
                OR (
                    BankTransactionId IS NOT NULL
                    AND LedgerTransactionId IS NOT NULL
                    AND MatchRule IS NOT NULL
                    AND UnmatchedReason IS NULL
                )
            ),

        CONSTRAINT CK_ReconciliationMatches_Unmatched
            CHECK (
                MatchStatus <> 'Unmatched'
                OR (
                    UnmatchedReason IS NOT NULL
                    AND (
                        (BankTransactionId IS NOT NULL
                         AND LedgerTransactionId IS NULL)
                        OR
                        (BankTransactionId IS NULL
                         AND LedgerTransactionId IS NOT NULL)
                    )
                )
            ),

        CONSTRAINT CK_ReconciliationMatches_DateDifference
            CHECK (
                DateDifference IS NULL
                OR DateDifference >= 0
            )
    );

    PRINT 'ReconciliationMatches table created.';
END
ELSE
BEGIN
    PRINT 'ReconciliationMatches table already exists.';
END;
GO

