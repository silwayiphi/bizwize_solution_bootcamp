USE master;
GO

IF DB_ID(N'MiniFinLedgerDB') IS NULL
BEGIN
    CREATE DATABASE MiniFinLedgerDB;
    PRINT 'Database created successfully.';
END
ELSE
BEGIN
    PRINT 'Database already exists.';
END;
GO

USE MiniFinLedgerDB;
GO

SELECT DB_NAME() AS CurrentDatabase;
GO