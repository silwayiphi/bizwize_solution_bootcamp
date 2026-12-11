using MiniFinLedger.API.Models;

namespace MiniFinLedger.API.Interfaces;

public interface ILedgerTransactionRepository
{
    Task BulkInsertAsync(
        int importBatchId,
        IReadOnlyList<LedgerTransaction> transactions,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<LedgerTransaction>> GetByBatchIdAsync(
        int importBatchId,
        bool? isValid = null,
        CancellationToken cancellationToken = default);
}