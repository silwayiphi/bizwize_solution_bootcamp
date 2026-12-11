using System.Data;
using Microsoft.Data.SqlClient;
using MiniFinLedger.API.Data;
using MiniFinLedger.API.DTOs;
using MiniFinLedger.API.Interfaces;

namespace MiniFinLedger.API.Repositories;

public class ImportBatchRepository : IImportBatchRepository
{
    private readonly SqlConnectionFactory _connectionFactory;

    public ImportBatchRepository(
        SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // 1. Create a new import batch
    public async Task<int> CreateAsync(
        CreateImportBatchDto batch,
        CancellationToken cancellationToken = default)
    {
        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        using var command = new SqlCommand(
            "dbo.usp_CreateImportBatch", connection);

        command.CommandType = CommandType.StoredProcedure;

        command.Parameters.Add(
            "@FileName", SqlDbType.NVarChar, 255)
            .Value = batch.FileName;

        command.Parameters.Add(
            "@FileType", SqlDbType.VarChar, 10)
            .Value = batch.FileType;

        command.Parameters.Add(
            "@SourceType", SqlDbType.VarChar, 20)
            .Value = batch.SourceType;

        command.Parameters.Add(
            "@FileHash", SqlDbType.Char, 64)
            .Value = batch.FileHash;

        command.Parameters.Add(
            "@FileSizeBytes", SqlDbType.BigInt)
            .Value = batch.FileSizeBytes;

        var result = await command.ExecuteScalarAsync(
            cancellationToken);

        return result is int batchId
            ? batchId
            : throw new InvalidOperationException(
                "Failed to retrieve the import batch ID.");
    }

    // 2. Check whether a file has already been imported
    public async Task<int?> GetExistingBatchIdAsync(
        string fileHash,
        string sourceType,
        CancellationToken cancellationToken = default)
    {
        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        using var command = new SqlCommand(
            "dbo.usp_GetImportBatchByHash", connection);

        command.CommandType = CommandType.StoredProcedure;

        command.Parameters.Add(
            "@FileHash", SqlDbType.Char, 64)
            .Value = fileHash;

        command.Parameters.Add(
            "@SourceType", SqlDbType.VarChar, 20)
            .Value = sourceType;

        using var reader =
            await command.ExecuteReaderAsync(
                cancellationToken);

        if (await reader.ReadAsync(cancellationToken))
        {
            return reader.GetInt32(
                reader.GetOrdinal("ImportBatchId"));
        }

        return null;
    }

    // 3. Update import batch status
    public async Task UpdateStatusAsync(
        UpdateImportBatchStatusDto batch,
        CancellationToken cancellationToken = default)
    {
        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        using var command = new SqlCommand(
            "dbo.usp_UpdateImportBatchStatus", connection);

        command.CommandType = CommandType.StoredProcedure;

        command.Parameters.Add(
            "@ImportBatchId", SqlDbType.Int)
            .Value = batch.ImportBatchId;

        command.Parameters.Add(
            "@Status", SqlDbType.VarChar, 20)
            .Value = batch.Status;

        command.Parameters.Add(
            "@TotalRecords", SqlDbType.Int)
            .Value = batch.TotalRecords;

        command.Parameters.Add(
            "@ValidRecords", SqlDbType.Int)
            .Value = batch.ValidRecords;

        command.Parameters.Add(
            "@InvalidRecords", SqlDbType.Int)
            .Value = batch.InvalidRecords;

        command.Parameters.Add(
            "@ErrorMessage", SqlDbType.NVarChar, 1000)
            .Value = (object?)batch.ErrorMessage
                     ?? DBNull.Value;

        await command.ExecuteNonQueryAsync(
            cancellationToken);
    }

    // 4. Retrieve import batches
    public async Task<IReadOnlyList<ImportBatchDto>> GetAllAsync(
        string? sourceType = null,
        string? status = null,
        CancellationToken cancellationToken = default)
    {
        var batches = new List<ImportBatchDto>();

        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        using var command = new SqlCommand(
            "dbo.usp_GetImportBatches", connection);

        command.CommandType = CommandType.StoredProcedure;

        command.Parameters.Add(
            "@SourceType", SqlDbType.VarChar, 20)
            .Value = (object?)sourceType ?? DBNull.Value;

        command.Parameters.Add(
            "@Status", SqlDbType.VarChar, 20)
            .Value = (object?)status ?? DBNull.Value;

        using var reader =
            await command.ExecuteReaderAsync(
                cancellationToken);

        while (await reader.ReadAsync(cancellationToken))
        {
            batches.Add(new ImportBatchDto
            {
                ImportBatchId = reader.GetInt32(
                    reader.GetOrdinal("ImportBatchId")),

                FileName = reader.GetString(
                    reader.GetOrdinal("FileName")),

                FileType = reader.GetString(
                    reader.GetOrdinal("FileType")),

                SourceType = reader.GetString(
                    reader.GetOrdinal("SourceType")),

                FileSizeBytes = reader.GetInt64(
                    reader.GetOrdinal("FileSizeBytes")),

                ImportedAt = DateTime.SpecifyKind(
                    reader.GetDateTime(
                        reader.GetOrdinal("ImportedAt")),
                    DateTimeKind.Utc),

                TotalRecords = reader.GetInt32(
                    reader.GetOrdinal("TotalRecords")),

                ValidRecords = reader.GetInt32(
                    reader.GetOrdinal("ValidRecords")),

                InvalidRecords = reader.GetInt32(
                    reader.GetOrdinal("InvalidRecords")),

                Status = reader.GetString(
                    reader.GetOrdinal("Status")),

                ErrorMessage = reader.IsDBNull(
                    reader.GetOrdinal("ErrorMessage"))
                    ? null
                    : reader.GetString(
                        reader.GetOrdinal("ErrorMessage"))
            });
        }

        return batches.AsReadOnly();
    }
}