# Mini-FinLedger backend (development candidate)
Requires .NET 8, existing MiniFinLedgerDB with the four tables, seven indexes and ten stored procedures already installed. No database scripts are overwritten. This is a consolidated alternative implementation, not a copy of your local source. It uses one data repository for atomic import and query operations instead of the earlier separate repository classes. Keep your original backend as a backup.

## Setup in WSL
Extract the backend folder alongside your existing backend (rename the original first). From the new backend run `dotnet restore`, `dotnet build`. Set `ConnectionStrings:MiniFinLedger` using .NET user secrets in this project (new secret ID). Use your current Windows host IP and SQL port, SQL login and a NEW password; do not commit credentials. `Encrypt=True;TrustServerCertificate=True` is for local development only. Run `dotnet run --launch-profile http`. Open http://localhost:5119/swagger.

## Test sequence
1. GET /api/DatabaseHealth -> 200.
2. GET /api/ImportBatches -> existing batches or [].
3. POST /api/ImportBatches/upload with Bank and your bank CSV, then Ledger and your ledger CSV. Record both IDs. Repeat same file -> 409. Wrong headers -> 400. Verify 2000 records each with the supplied datasets.
4. GET /api/ImportBatches/{id}/bank or /ledger; use isValid=false to inspect invalid records. Check raw values and null normalized values.
5. POST /api/Reconciliation with bankBatchId and ledgerBatchId. Save run GUID. GET results, summary, unmatched. Verify every source row appears once, matched pairs count twice in matched transactions, and totals equal source counts.
6. PATCH /api/Reconciliation/exceptions/{id} with reviewStatus and reviewNotes. Resolved requires notes. Review does not alter financial match status.
7. GET /api/Reconciliation/{run}/export?format=csv or xlsx.

## Provisional rules and limitations
Conservative positive invoice receipts only: unique eligible normalized reference on each side, equal amount/customer, bank receipt types EFT_CREDIT/CARD_SETTLE/RTC_CREDIT/INSTANT_PAY, ledger D, date difference <=3 calendar days. No forced duplicate matches, POS matching, fee adjustments, reversals or credit-note matching. These rules need business approval. Invalid records remain stored; malformed files or oversized fields reject the whole file. Each file is imported atomically; two files are not an atomic pair. Failed imports roll back including batch metadata. XLSX uses first sheet; original Excel formatting is not preserved. CSV/XLSX reports are supported, PDF is not. No authentication, run registry, pagination, or production deployment hardening yet. Local development only. Package versions are initial pins, review vulnerabilities and compatibility. No .NET SDK or SQL Server in generation environment; build and integration tests have not been executed. Existing database permissions must allow procedures and bulk insertion. Do not expose API publicly.
