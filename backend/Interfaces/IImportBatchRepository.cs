using MiniFinLedger.API.DTOs;

namespace MiniFinLedger.API.Interfaces;

public interface IImportBatchRepository
{
    Task<int> CreateAsync(
        CreateImportBatchDto batch,
        CancellationToken cancellationToken = default);

    Task<int?> GetExistingBatchIdAsync(
        string fileHash,
        string sourceType,
        CancellationToken cancellationToken = default);

    Task UpdateStatusAsync(
        UpdateImportBatchStatusDto batch,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<ImportBatchDto>> GetAllAsync(
        string? sourceType = null,
        string? status = null,
        CancellationToken cancellationToken = default);
}