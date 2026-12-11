using System.Data;
using Microsoft.Data.SqlClient;
using MiniFinLedger.API.Data;
using MiniFinLedger.API.Interfaces;
using MiniFinLedger.API.Models;

namespace MiniFinLedger.API.Repositories;

public class LedgerTransactionRepository
    : ILedgerTransactionRepository
{
    private readonly SqlConnectionFactory _connectionFactory;

    public LedgerTransactionRepository(
        SqlConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // 1. Insert multiple ledger transactions
    public async Task BulkInsertAsync(
        int importBatchId,
        IReadOnlyList<LedgerTransaction> transactions,
        CancellationToken cancellationToken = default)
    {
        if (importBatchId <= 0)
        {
            throw new ArgumentException(
                "Invalid import batch ID.");
        }

        if (transactions.Count == 0)
        {
            return;
        }

        using var table = CreateDataTable(
            importBatchId, transactions);

        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        await using var transaction =
            (SqlTransaction)await connection.BeginTransactionAsync(
                cancellationToken);

        try
        {
            // Confirm that the batch belongs to a ledger file
            using var checkCommand = new SqlCommand(
                """
                SELECT COUNT(*)
                FROM dbo.ImportBatches WITH (UPDLOCK, HOLDLOCK)
                WHERE ImportBatchId = @ImportBatchId
                  AND SourceType = 'Ledger'
                  AND Status = 'Processing';
                """,
                connection,
                transaction);

            checkCommand.Parameters.Add(
                "@ImportBatchId", SqlDbType.Int)
                .Value = importBatchId;

            var batchCount = Convert.ToInt32(
                await checkCommand.ExecuteScalarAsync(
                    cancellationToken));

            if (batchCount == 0)
            {
                throw new InvalidOperationException(
                    "A processing ledger import batch is required.");
            }

            using var bulkCopy = new SqlBulkCopy(
                connection,
                SqlBulkCopyOptions.CheckConstraints |
                SqlBulkCopyOptions.KeepNulls,
                transaction);

            bulkCopy.DestinationTableName =
                "dbo.LedgerTransactions";

            bulkCopy.BatchSize = 1000;
            bulkCopy.BulkCopyTimeout = 60;

            foreach (DataColumn column in table.Columns)
            {
                bulkCopy.ColumnMappings.Add(
                    column.ColumnName,
                    column.ColumnName);
            }

            await bulkCopy.WriteToServerAsync(
                table,
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);
        }
        catch
        {
            if (transaction.Connection is not null)
            {
                await transaction.RollbackAsync(
                    CancellationToken.None);
            }

            throw;
        }
    }

    // 2. Convert C# objects into a DataTable
    private static DataTable CreateDataTable(
        int importBatchId,
        IReadOnlyList<LedgerTransaction> transactions)
    {
        var table = new DataTable();

        table.Columns.Add("ImportBatchId", typeof(int));
        table.Columns.Add("LedgerEntryId", typeof(string));
        table.Columns.Add("RawPostingDate", typeof(string));
        table.Columns.Add("InvoiceRef", typeof(string));
        table.Columns.Add("CustomerCode", typeof(string));
        table.Columns.Add("Narration", typeof(string));
        table.Columns.Add("RawAmount", typeof(string));
        table.Columns.Add("DrCr", typeof(string));
        table.Columns.Add("PostingDate", typeof(DateTime));
        table.Columns.Add("NormalizedReference", typeof(string));
        table.Columns.Add("NormalizedCustomerCode", typeof(string));
        table.Columns.Add("Amount", typeof(decimal));
        table.Columns.Add("SourceRowNumber", typeof(int));
        table.Columns.Add("IsValid", typeof(bool));
        table.Columns.Add("ValidationMessage", typeof(string));

        foreach (var item in transactions)
        {
            table.Rows.Add(
                importBatchId,
                ToDbValue(item.LedgerEntryId),
                ToDbValue(item.RawPostingDate),
                ToDbValue(item.InvoiceRef),
                ToDbValue(item.CustomerCode),
                ToDbValue(item.Narration),
                ToDbValue(item.RawAmount),
                ToDbValue(item.DrCr),
                ToDbValue(item.PostingDate),
                ToDbValue(item.NormalizedReference),
                ToDbValue(item.NormalizedCustomerCode),
                ToDbValue(item.Amount),
                item.SourceRowNumber,
                item.IsValid,
                ToDbValue(item.ValidationMessage));
        }

        return table;
    }

    // 3. Convert C# null into SQL NULL
    private static object ToDbValue(object? value)
    {
        return value ?? DBNull.Value;
    }

    // 4. Retrieve ledger transactions
    public async Task<IReadOnlyList<LedgerTransaction>>
        GetByBatchIdAsync(
            int importBatchId,
            bool? isValid = null,
            CancellationToken cancellationToken = default)
    {
        var transactions = new List<LedgerTransaction>();

        await using var connection =
            await _connectionFactory.CreateConnectionAsync(
                cancellationToken);

        using var command = new SqlCommand(
            "dbo.usp_GetLedgerTransactions",
            connection);

        command.CommandType = CommandType.StoredProcedure;

        command.Parameters.Add(
            "@ImportBatchId", SqlDbType.Int)
            .Value = importBatchId;

        command.Parameters.Add(
            "@IsValid", SqlDbType.Bit)
            .Value = ToDbValue(isValid);

        using var reader =
            await command.ExecuteReaderAsync(
                cancellationToken);

        while (await reader.ReadAsync(cancellationToken))
        {
            transactions.Add(new LedgerTransaction
            {
                LedgerTransactionId = reader.GetInt32(
                    reader.GetOrdinal("LedgerTransactionId")),

                ImportBatchId = reader.GetInt32(
                    reader.GetOrdinal("ImportBatchId")),

                LedgerEntryId =
                    GetNullableString(reader, "LedgerEntryId"),

                RawPostingDate =
                    GetNullableString(reader, "RawPostingDate"),

                InvoiceRef =
                    GetNullableString(reader, "InvoiceRef"),

                CustomerCode =
                    GetNullableString(reader, "CustomerCode"),

                Narration =
                    GetNullableString(reader, "Narration"),

                RawAmount =
                    GetNullableString(reader, "RawAmount"),

                DrCr =
                    GetNullableString(reader, "DrCr"),

                PostingDate =
                    GetNullableDateTime(reader, "PostingDate"),

                NormalizedReference =
                    GetNullableString(
                        reader, "NormalizedReference"),

                NormalizedCustomerCode =
                    GetNullableString(
                        reader, "NormalizedCustomerCode"),

                Amount =
                    GetNullableDecimal(reader, "Amount"),

                SourceRowNumber = reader.GetInt32(
                    reader.GetOrdinal("SourceRowNumber")),

                IsValid = reader.GetBoolean(
                    reader.GetOrdinal("IsValid")),

                ValidationMessage =
                    GetNullableString(
                        reader, "ValidationMessage")
            });
        }

        return transactions.AsReadOnly();
    }

    // 5. Read nullable database values
    private static string? GetNullableString(
        SqlDataReader reader,
        string columnName)
    {
        int ordinal = reader.GetOrdinal(columnName);

        return reader.IsDBNull(ordinal)
            ? null
            : reader.GetString(ordinal);
    }

    private static DateTime? GetNullableDateTime(
        SqlDataReader reader,
        string columnName)
    {
        int ordinal = reader.GetOrdinal(columnName);

        return reader.IsDBNull(ordinal)
            ? null
            : reader.GetDateTime(ordinal);
    }

    private static decimal? GetNullableDecimal(
        SqlDataReader reader,
        string columnName)
    {
        int ordinal = reader.GetOrdinal(columnName);

        return reader.IsDBNull(ordinal)
            ? null
            : reader.GetDecimal(ordinal);
    }
}