USE MiniFinLedgerDB;
GO

SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
GO

-- =============================================
-- TEST 1: IMPORT BATCH OPERATIONS
-- =============================================

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @TestHash CHAR(64);

    SET @TestHash = CONVERT(
        CHAR(64),
        HASHBYTES('SHA2_256', CONVERT(VARCHAR(36), NEWID())),
        2
    );

    DECLARE @CreatedBatch TABLE
    (
        ImportBatchId INT
    );

    DECLARE @ImportBatchId INT;

    -- Create a test import batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'test_bank_statement.csv',
        @FileType = 'CSV',
        @SourceType = 'Bank',
        @FileHash = @TestHash,
        @FileSizeBytes = 1024;

    SELECT @ImportBatchId = ImportBatchId
    FROM @CreatedBatch;

    IF @ImportBatchId IS NULL
        THROW 51001, 'Batch creation failed.', 1;

    PRINT 'PASS: Import batch created.';

    -- Test duplicate file lookup
    EXEC dbo.usp_GetImportBatchByHash
        @FileHash = @TestHash,
        @SourceType = 'Bank';

    -- Update import status
    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @ImportBatchId,
        @Status = 'Processing',
        @TotalRecords = 0,
        @ValidRecords = 0,
        @InvalidRecords = 0;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.ImportBatches
        WHERE ImportBatchId = @ImportBatchId
          AND Status = 'Processing'
    )
        THROW 51002, 'Status update failed.', 1;

    PRINT 'PASS: Import batch status updated.';

    -- Retrieve import history
    EXEC dbo.usp_GetImportBatches
        @SourceType = 'Bank',
        @Status = 'Processing';

    -- Remove test data
    ROLLBACK TRANSACTION;

    PRINT 'PASS: Test data rolled back.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- =============================================
-- TEST 2: BANK TRANSACTION OPERATIONS
-- =============================================

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @TestHash CHAR(64);

    SET @TestHash = CONVERT(
        CHAR(64),
        HASHBYTES(
            'SHA2_256',
            CONVERT(VARCHAR(36), NEWID())
        ),
        2
    );

    DECLARE @CreatedBatch TABLE
    (
        ImportBatchId INT
    );

    DECLARE @ImportBatchId INT;

    -- Create a bank import batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'test_bank_transactions.csv',
        @FileType = 'CSV',
        @SourceType = 'Bank',
        @FileHash = @TestHash,
        @FileSizeBytes = 2048;

    SELECT @ImportBatchId = ImportBatchId
    FROM @CreatedBatch;

    -- Update batch status
    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @ImportBatchId,
        @Status = 'Processing',
        @TotalRecords = 0,
        @ValidRecords = 0,
        @InvalidRecords = 0;

    -- Insert a valid bank transaction
    INSERT INTO dbo.BankTransactions
    (
        ImportBatchId,
        StatementLineId,
        RawValueDate,
        TransactionType,
        Reference,
        Description,
        RawAmount,
        ValueDate,
        NormalizedReference,
        Amount,
        CustomerCode,
        SourceRowNumber,
        IsValid,
        ValidationMessage
    )
    VALUES
    (
        @ImportBatchId,
        'BANK-TEST-001',
        '2026-11-15',
        'Credit',
        ' inv-1001 ',
        'Payment from CUST001',
        '1500.50',
        '2026-11-15',
        'INV-1001',
        1500.50,
        'CUST001',
        1,
        1,
        NULL
    );

    PRINT 'PASS: Valid bank transaction inserted.';

    -- Insert an invalid bank transaction
    INSERT INTO dbo.BankTransactions
    (
        ImportBatchId,
        StatementLineId,
        RawValueDate,
        TransactionType,
        Reference,
        Description,
        RawAmount,
        ValueDate,
        NormalizedReference,
        Amount,
        CustomerCode,
        SourceRowNumber,
        IsValid,
        ValidationMessage
    )
    VALUES
    (
        @ImportBatchId,
        'BANK-TEST-002',
        '2026-11-16',
        'Credit',
        'INV-1002',
        'Payment from CUST002',
        'N/A',
        '2026-11-16',
        'INV-1002',
        NULL,
        'CUST002',
        2,
        0,
        'Invalid transaction amount.'
    );

    PRINT 'PASS: Invalid bank transaction preserved.';

    -- Verify valid transaction count
    IF (
        SELECT COUNT(*)
        FROM dbo.BankTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND IsValid = 1
    ) <> 1
        THROW 51003, 'Valid transaction count incorrect.', 1;

    -- Verify invalid transaction count
    IF (
        SELECT COUNT(*)
        FROM dbo.BankTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND IsValid = 0
    ) <> 1
        THROW 51004, 'Invalid transaction count incorrect.', 1;

    PRINT 'PASS: Transaction counts verified.';

    -- Retrieve all bank transactions
    PRINT 'TEST: Retrieve all bank transactions.';

    EXEC dbo.usp_GetBankTransactions
        @ImportBatchId = @ImportBatchId;

    -- Retrieve valid bank transactions
    PRINT 'TEST: Retrieve valid bank transactions.';

    EXEC dbo.usp_GetBankTransactions
        @ImportBatchId = @ImportBatchId,
        @IsValid = 1;

    -- Retrieve invalid bank transactions
    PRINT 'TEST: Retrieve invalid bank transactions.';

    EXEC dbo.usp_GetBankTransactions
        @ImportBatchId = @ImportBatchId,
        @IsValid = 0;

    -- Complete the import batch
    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @ImportBatchId,
        @Status = 'Completed',
        @TotalRecords = 2,
        @ValidRecords = 1,
        @InvalidRecords = 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.ImportBatches
        WHERE ImportBatchId = @ImportBatchId
          AND Status = 'Completed'
          AND TotalRecords = 2
          AND ValidRecords = 1
          AND InvalidRecords = 1
    )
        THROW 51005, 'Batch completion failed.', 1;

    PRINT 'PASS: Bank import batch completed.';

    -- Remove test data
    ROLLBACK TRANSACTION;

    PRINT 'PASS: Bank transaction test data rolled back.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- =============================================
-- TEST 3: LEDGER TRANSACTION OPERATIONS
-- =============================================

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @TestHash CHAR(64);

    SET @TestHash = CONVERT(
        CHAR(64),
        HASHBYTES(
            'SHA2_256',
            CONVERT(VARCHAR(36), NEWID())
        ),
        2
    );

    DECLARE @CreatedBatch TABLE
    (
        ImportBatchId INT
    );

    DECLARE @ImportBatchId INT;

    -- Create ledger import batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'test_ledger_transactions.csv',
        @FileType = 'CSV',
        @SourceType = 'Ledger',
        @FileHash = @TestHash,
        @FileSizeBytes = 2048;

    SELECT @ImportBatchId = ImportBatchId
    FROM @CreatedBatch;

    -- Update import status
    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @ImportBatchId,
        @Status = 'Processing',
        @TotalRecords = 0,
        @ValidRecords = 0,
        @InvalidRecords = 0;

    -- Insert synthetic ledger transactions
    INSERT INTO dbo.LedgerTransactions
    (
        ImportBatchId,
        LedgerEntryId,
        RawPostingDate,
        InvoiceRef,
        CustomerCode,
        Narration,
        RawAmount,
        DrCr,
        PostingDate,
        NormalizedReference,
        NormalizedCustomerCode,
        Amount,
        SourceRowNumber,
        IsValid,
        ValidationMessage
    )
    VALUES

    -- Record 1: Valid transaction
    (
        @ImportBatchId,
        'GL-TEST-001',
        '2026-11-15',
        ' inv-1001 ',
        ' cust001 ',
        'Customer invoice payment',
        '1500.50',
        'Cr',
        '2026-11-15',
        'INV-1001',
        'CUST001',
        1500.50,
        1,
        1,
        NULL
    ),

    -- Record 2: Invalid amount
    (
        @ImportBatchId,
        'GL-TEST-002',
        '2026-11-16',
        'INV-1002',
        'CUST002',
        'Customer invoice payment',
        'N/A',
        'Cr',
        '2026-11-16',
        'INV-1002',
        'CUST002',
        NULL,
        2,
        0,
        'Invalid transaction amount.'
    ),

    -- Record 3: Missing posting date
    (
        @ImportBatchId,
        'GL-TEST-003',
        NULL,
        'INV-1003',
        'CUST003',
        'Customer invoice payment',
        '2500.00',
        'Cr',
        NULL,
        'INV-1003',
        'CUST003',
        2500.00,
        3,
        0,
        'Missing posting date.'
    ),

    -- Record 4: Invalid posting date
    (
        @ImportBatchId,
        'GL-TEST-004',
        '2026-11-31',
        'INV-1004',
        'CUST004',
        'Customer invoice payment',
        '3500.00',
        'Cr',
        NULL,
        'INV-1004',
        'CUST004',
        3500.00,
        4,
        0,
        'Invalid posting date.'
    );

    PRINT 'PASS: Ledger transactions inserted.';

    -- Verify total records
    IF (
        SELECT COUNT(*)
        FROM dbo.LedgerTransactions
        WHERE ImportBatchId = @ImportBatchId
    ) <> 4
        THROW 51006, 'Incorrect total ledger records.', 1;

    -- Verify valid records
    IF (
        SELECT COUNT(*)
        FROM dbo.LedgerTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND IsValid = 1
    ) <> 1
        THROW 51007, 'Incorrect valid ledger records.', 1;

    -- Verify invalid records
    IF (
        SELECT COUNT(*)
        FROM dbo.LedgerTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND IsValid = 0
    ) <> 3
        THROW 51008, 'Incorrect invalid ledger records.', 1;

    PRINT 'PASS: Ledger transaction counts verified.';

    -- Verify normalised values
    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.LedgerTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND LedgerEntryId = 'GL-TEST-001'
          AND NormalizedReference = 'INV-1001'
          AND NormalizedCustomerCode = 'CUST001'
          AND Amount = 1500.50
          AND IsValid = 1
    )
        THROW 51009, 'Normalised values not stored correctly.', 1;

    PRINT 'PASS: Normalised ledger values verified.';

    -- Verify preservation of invalid date
    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.LedgerTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND LedgerEntryId = 'GL-TEST-004'
          AND RawPostingDate = '2026-11-31'
          AND PostingDate IS NULL
          AND IsValid = 0
    )
        THROW 51010, 'Invalid date not preserved.', 1;

    PRINT 'PASS: Invalid raw posting date preserved.';

    -- Retrieve all ledger transactions
    PRINT 'TEST: Retrieve all ledger transactions.';

    EXEC dbo.usp_GetLedgerTransactions
        @ImportBatchId = @ImportBatchId;

    -- Retrieve valid transactions
    PRINT 'TEST: Retrieve valid ledger transactions.';

    EXEC dbo.usp_GetLedgerTransactions
        @ImportBatchId = @ImportBatchId,
        @IsValid = 1;

    -- Retrieve invalid transactions
    PRINT 'TEST: Retrieve invalid ledger transactions.';

    EXEC dbo.usp_GetLedgerTransactions
        @ImportBatchId = @ImportBatchId,
        @IsValid = 0;

    -- Complete ledger import batch
    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @ImportBatchId,
        @Status = 'Completed',
        @TotalRecords = 4,
        @ValidRecords = 1,
        @InvalidRecords = 3;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.ImportBatches
        WHERE ImportBatchId = @ImportBatchId
          AND Status = 'Completed'
          AND TotalRecords = 4
          AND ValidRecords = 1
          AND InvalidRecords = 3
    )
        THROW 51011, 'Ledger batch completion failed.', 1;

    PRINT 'PASS: Ledger import batch completed.';

    -- Remove synthetic test records
    ROLLBACK TRANSACTION;

    PRINT 'PASS: Ledger transaction test data rolled back.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- =============================================
-- TEST 4: DUPLICATE PROTECTION
-- =============================================

-- Expected constraint violations are handled
-- individually during this test.
SET XACT_ABORT OFF;
GO

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @TestHash CHAR(64);

    SET @TestHash = CONVERT(
        CHAR(64),
        HASHBYTES(
            'SHA2_256',
            CONVERT(VARCHAR(36), NEWID())
        ),
        2
    );

    DECLARE @CreatedBatch TABLE
    (
        ImportBatchId INT
    );

    DECLARE @ImportBatchId INT;

    -- Create original import batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'duplicate_test.csv',
        @FileType = 'CSV',
        @SourceType = 'Bank',
        @FileHash = @TestHash,
        @FileSizeBytes = 1024;

    SELECT @ImportBatchId = ImportBatchId
    FROM @CreatedBatch;

    -- =========================================
    -- TEST 4.1: Duplicate file hash
    -- =========================================

    BEGIN TRY

        EXEC dbo.usp_CreateImportBatch
            @FileName = 'renamed_duplicate.csv',
            @FileType = 'CSV',
            @SourceType = 'Bank',
            @FileHash = @TestHash,
            @FileSizeBytes = 1024;

        THROW 51012, 'Duplicate file was accepted.', 1;

    END TRY

    BEGIN CATCH

        IF ERROR_NUMBER() NOT IN (2601, 2627)
            THROW;

        PRINT 'PASS: Duplicate file rejected.';

    END CATCH;

    -- =========================================
    -- TEST 4.2: Insert original bank record
    -- =========================================

    INSERT INTO dbo.BankTransactions
    (
        ImportBatchId,
        StatementLineId,
        RawValueDate,
        Reference,
        RawAmount,
        ValueDate,
        NormalizedReference,
        Amount,
        SourceRowNumber,
        IsValid
    )
    VALUES
    (
        @ImportBatchId,
        'BANK-DUP-001',
        '2026-11-15',
        'INV-1001',
        '1500.50',
        '2026-11-15',
        'INV-1001',
        1500.50,
        1,
        1
    );

    PRINT 'PASS: Original bank transaction inserted.';

    -- =========================================
    -- TEST 4.3: Duplicate source row
    -- =========================================

    BEGIN TRY

        INSERT INTO dbo.BankTransactions
        (
            ImportBatchId,
            StatementLineId,
            ValueDate,
            NormalizedReference,
            Amount,
            SourceRowNumber,
            IsValid
        )
        VALUES
        (
            @ImportBatchId,
            'BANK-DUP-002',
            '2026-11-15',
            'INV-1002',
            2000.00,
            1,
            1
        );

        THROW 51013, 'Duplicate source row accepted.', 1;

    END TRY

    BEGIN CATCH

        IF ERROR_NUMBER() NOT IN (2601, 2627)
            THROW;

        PRINT 'PASS: Duplicate source row rejected.';

    END CATCH;

    -- =========================================
    -- TEST 4.4: Repeated invoice reference
    -- =========================================

    INSERT INTO dbo.BankTransactions
    (
        ImportBatchId,
        StatementLineId,
        RawValueDate,
        Reference,
        RawAmount,
        ValueDate,
        NormalizedReference,
        Amount,
        SourceRowNumber,
        IsValid
    )
    VALUES
    (
        @ImportBatchId,
        'BANK-DUP-003',
        '2026-11-15',
        'INV-1001',
        '1500.50',
        '2026-11-15',
        'INV-1001',
        1500.50,
        2,
        1
    );

    IF (
        SELECT COUNT(*)
        FROM dbo.BankTransactions
        WHERE ImportBatchId = @ImportBatchId
          AND NormalizedReference = 'INV-1001'
    ) <> 2
        THROW 51014, 'Repeated reference not preserved.', 1;

    PRINT 'PASS: Repeated invoice references preserved.';

    -- Retrieve transactions
    EXEC dbo.usp_GetBankTransactions
        @ImportBatchId = @ImportBatchId;

    -- Remove test records
    ROLLBACK TRANSACTION;

    PRINT 'PASS: Duplicate protection test data rolled back.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

SET XACT_ABORT ON;
GO

-- =============================================
-- TEST 5: RECONCILIATION OPERATIONS
-- =============================================

SET XACT_ABORT OFF;
GO

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @BankBatchId INT;
    DECLARE @LedgerBatchId INT;

    DECLARE @RunId UNIQUEIDENTIFIER = NEWID();

    DECLARE @BankHash CHAR(64);
    DECLARE @LedgerHash CHAR(64);

    SET @BankHash = CONVERT(
        CHAR(64),
        HASHBYTES('SHA2_256', CONVERT(VARCHAR(36), NEWID())),
        2
    );

    SET @LedgerHash = CONVERT(
        CHAR(64),
        HASHBYTES('SHA2_256', CONVERT(VARCHAR(36), NEWID())),
        2
    );

    DECLARE @CreatedBatch TABLE
    (
        ImportBatchId INT
    );

    -- Create bank batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'reconciliation_bank_test.csv',
        @FileType = 'CSV',
        @SourceType = 'Bank',
        @FileHash = @BankHash,
        @FileSizeBytes = 1024;

    SELECT @BankBatchId = ImportBatchId
    FROM @CreatedBatch;

    DELETE FROM @CreatedBatch;

    -- Create ledger batch
    INSERT INTO @CreatedBatch
    EXEC dbo.usp_CreateImportBatch
        @FileName = 'reconciliation_ledger_test.csv',
        @FileType = 'CSV',
        @SourceType = 'Ledger',
        @FileHash = @LedgerHash,
        @FileSizeBytes = 1024;

    SELECT @LedgerBatchId = ImportBatchId
    FROM @CreatedBatch;

    PRINT 'PASS: Reconciliation import batches created.';

    -- Insert bank transactions
    INSERT INTO dbo.BankTransactions
    (
        ImportBatchId,
        StatementLineId,
        RawValueDate,
        TransactionType,
        Reference,
        RawAmount,
        ValueDate,
        NormalizedReference,
        Amount,
        CustomerCode,
        SourceRowNumber,
        IsValid
    )
    VALUES
    (
        @BankBatchId, 'BANK-R001',
        '2026-11-15', 'Credit',
        'INV-1001', '1500.50',
        '2026-11-15', 'INV-1001',
        1500.50, 'CUST001', 1, 1
    ),
    (
        @BankBatchId, 'BANK-R002',
        '2026-11-17', 'Credit',
        'INV-1002', '2000.00',
        '2026-11-17', 'INV-1002',
        2000.00, 'CUST002', 2, 1
    ),
    (
        @BankBatchId, 'BANK-R003',
        '2026-11-18', 'Credit',
        'INV-1003', '3000.00',
        '2026-11-18', 'INV-1003',
        3000.00, 'CUST003', 3, 1
    );

    -- Insert ledger transactions
    INSERT INTO dbo.LedgerTransactions
    (
        ImportBatchId,
        LedgerEntryId,
        RawPostingDate,
        InvoiceRef,
        CustomerCode,
        RawAmount,
        DrCr,
        PostingDate,
        NormalizedReference,
        NormalizedCustomerCode,
        Amount,
        SourceRowNumber,
        IsValid
    )
    VALUES
    (
        @LedgerBatchId, 'GL-R001',
        '2026-11-15', 'INV-1001',
        'CUST001', '1500.50', 'Cr',
        '2026-11-15', 'INV-1001',
        'CUST001', 1500.50, 1, 1
    ),
    (
        @LedgerBatchId, 'GL-R002',
        '2026-11-17', 'INV-1002',
        'CUST002', '2000.00', 'Cr',
        '2026-11-17', 'INV-1002',
        'CUST002', 2000.00, 2, 1
    ),
    (
        @LedgerBatchId, 'GL-R003',
        '2026-11-18', 'INV-1004',
        'CUST004', '4000.00', 'Cr',
        '2026-11-18', 'INV-1004',
        'CUST004', 4000.00, 3, 1
    );

    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @BankBatchId,
        @Status = 'Completed',
        @TotalRecords = 3,
        @ValidRecords = 3,
        @InvalidRecords = 0;

    EXEC dbo.usp_UpdateImportBatchStatus
        @ImportBatchId = @LedgerBatchId,
        @Status = 'Completed',
        @TotalRecords = 3,
        @ValidRecords = 3,
        @InvalidRecords = 0;

    PRINT 'PASS: Six source transactions inserted.';

    DECLARE @Bank1 INT;
    DECLARE @Bank2 INT;
    DECLARE @Bank3 INT;

    DECLARE @Ledger1 INT;
    DECLARE @Ledger2 INT;
    DECLARE @Ledger3 INT;

    SELECT @Bank1 = BankTransactionId
    FROM dbo.BankTransactions
    WHERE ImportBatchId = @BankBatchId
      AND SourceRowNumber = 1;

    SELECT @Bank2 = BankTransactionId
    FROM dbo.BankTransactions
    WHERE ImportBatchId = @BankBatchId
      AND SourceRowNumber = 2;

    SELECT @Bank3 = BankTransactionId
    FROM dbo.BankTransactions
    WHERE ImportBatchId = @BankBatchId
      AND SourceRowNumber = 3;

    SELECT @Ledger1 = LedgerTransactionId
    FROM dbo.LedgerTransactions
    WHERE ImportBatchId = @LedgerBatchId
      AND SourceRowNumber = 1;

    SELECT @Ledger2 = LedgerTransactionId
    FROM dbo.LedgerTransactions
    WHERE ImportBatchId = @LedgerBatchId
      AND SourceRowNumber = 2;

    SELECT @Ledger3 = LedgerTransactionId
    FROM dbo.LedgerTransactions
    WHERE ImportBatchId = @LedgerBatchId
      AND SourceRowNumber = 3;

    -- Insert matched transaction pairs
    INSERT INTO dbo.ReconciliationMatches
    (
        ReconciliationRunId,
        BankTransactionId,
        LedgerTransactionId,
        MatchStatus,
        MatchRule,
        AmountDifference,
        DateDifference,
        ReviewStatus
    )
    VALUES
    (
        @RunId, @Bank1, @Ledger1,
        'Matched', 'EXACT_MATCH',
        0.00, 0, 'NotRequired'
    ),
    (
        @RunId, @Bank2, @Ledger2,
        'Matched', 'EXACT_MATCH',
        0.00, 0, 'NotRequired'
    );

    PRINT 'PASS: Two matched pairs inserted.';

    -- Insert unmatched transactions
    INSERT INTO dbo.ReconciliationMatches
    (
        ReconciliationRunId,
        BankTransactionId,
        LedgerTransactionId,
        MatchStatus,
        UnmatchedReason,
        ReviewStatus
    )
    VALUES
    (
        @RunId, @Bank3, NULL,
        'Unmatched',
        'NO_LEDGER_MATCH',
        'Pending'
    ),
    (
        @RunId, NULL, @Ledger3,
        'Unmatched',
        'NO_BANK_MATCH',
        'Pending'
    );

    PRINT 'PASS: Two unmatched transactions inserted.';

    -- Test duplicate bank reconciliation
    BEGIN TRY

        INSERT INTO dbo.ReconciliationMatches
        (
            ReconciliationRunId,
            BankTransactionId,
            MatchStatus,
            UnmatchedReason,
            ReviewStatus
        )
        VALUES
        (
            @RunId,
            @Bank1,
            'Unmatched',
            'DUPLICATE_TEST',
            'Pending'
        );

        THROW 51015, 'Duplicate bank result accepted.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() NOT IN (2601, 2627)
            THROW;

        PRINT 'PASS: Duplicate bank reconciliation rejected.';

    END CATCH;

    -- Test duplicate ledger reconciliation
    BEGIN TRY

        INSERT INTO dbo.ReconciliationMatches
        (
            ReconciliationRunId,
            LedgerTransactionId,
            MatchStatus,
            UnmatchedReason,
            ReviewStatus
        )
        VALUES
        (
            @RunId,
            @Ledger1,
            'Unmatched',
            'DUPLICATE_TEST',
            'Pending'
        );

        THROW 51016, 'Duplicate ledger result accepted.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() NOT IN (2601, 2627)
            THROW;

        PRINT 'PASS: Duplicate ledger reconciliation rejected.';

    END CATCH;

    -- Retrieve all reconciliation results
    PRINT 'TEST: All reconciliation results.';

    EXEC dbo.usp_GetReconciliationResults
        @ReconciliationRunId = @RunId;

    -- Retrieve matched transactions
    PRINT 'TEST: Matched results.';

    EXEC dbo.usp_GetReconciliationResults
        @ReconciliationRunId = @RunId,
        @MatchStatus = 'Matched';

    -- Retrieve unmatched transactions
    PRINT 'TEST: Unmatched results.';

    EXEC dbo.usp_GetUnmatchedTransactions
        @ReconciliationRunId = @RunId;

    -- Verify result count
    IF (
        SELECT COUNT(*)
        FROM dbo.ReconciliationMatches
        WHERE ReconciliationRunId = @RunId
    ) <> 4
        THROW 51017, 'Incorrect reconciliation result count.', 1;

    PRINT 'PASS: Reconciliation result count verified.';

    DECLARE @ExceptionId INT;

    SELECT @ExceptionId = ReconciliationMatchId
    FROM dbo.ReconciliationMatches
    WHERE ReconciliationRunId = @RunId
      AND BankTransactionId = @Bank3
      AND MatchStatus = 'Unmatched';

    -- Start reviewing the exception
    EXEC dbo.usp_UpdateExceptionReview
        @ReconciliationMatchId = @ExceptionId,
        @ReviewStatus = 'InReview',
        @ReviewNotes = 'Investigating missing ledger entry.';

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.ReconciliationMatches
        WHERE ReconciliationMatchId = @ExceptionId
          AND ReviewStatus = 'InReview'
    )
        THROW 51018, 'Exception review update failed.', 1;

    PRINT 'PASS: Exception moved to InReview.';

    -- Resolve the exception
    EXEC dbo.usp_UpdateExceptionReview
        @ReconciliationMatchId = @ExceptionId,
        @ReviewStatus = 'Resolved',
        @ReviewNotes = 'Missing ledger entry investigated and documented.';

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.ReconciliationMatches
        WHERE ReconciliationMatchId = @ExceptionId
          AND ReviewStatus = 'Resolved'
          AND MatchStatus = 'Unmatched'
          AND ReviewedAt IS NOT NULL
    )
        THROW 51019, 'Exception resolution failed.', 1;

    PRINT 'PASS: Exception resolved successfully.';

    DECLARE @Summary TABLE
    (
        ReconciliationRunId UNIQUEIDENTIFIER,
        TotalResults INT,
        TotalBankTransactions INT,
        TotalLedgerTransactions INT,
        TotalTransactions INT,
        MatchedPairs INT,
        MatchedTransactions INT,
        UnmatchedTransactions INT,
        UnmatchedBankTransactions INT,
        UnmatchedLedgerTransactions INT,
        ResolvedExceptions INT,
        OutstandingExceptions INT,
        MatchRate DECIMAL(5,2)
    );

    INSERT INTO @Summary
    EXEC dbo.usp_GetReconciliationSummary
        @ReconciliationRunId = @RunId;

    IF NOT EXISTS
    (
        SELECT 1
        FROM @Summary
        WHERE ReconciliationRunId = @RunId
          AND TotalResults = 4
          AND TotalBankTransactions = 3
          AND TotalLedgerTransactions = 3
          AND TotalTransactions = 6
          AND MatchedPairs = 2
          AND MatchedTransactions = 4
          AND UnmatchedTransactions = 2
          AND UnmatchedBankTransactions = 1
          AND UnmatchedLedgerTransactions = 1
          AND ResolvedExceptions = 1
          AND OutstandingExceptions = 1
          AND MatchRate = 66.67
    )
        THROW 51020, 'Reconciliation summary incorrect.', 1;

    SELECT * FROM @Summary;

    PRINT 'PASS: Reconciliation summary calculations verified.';

    ROLLBACK TRANSACTION;

    PRINT 'PASS: Reconciliation test data rolled back.';
    PRINT 'PASS: All reconciliation tests completed.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

SET XACT_ABORT ON;
GO