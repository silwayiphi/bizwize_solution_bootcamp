using Microsoft.Data.SqlClient;
namespace MiniFinLedger.API.Data;
public sealed class SqlConnectionFactory(IConfiguration configuration)
{
    public async Task<SqlConnection> CreateConnectionAsync(CancellationToken ct = default)
    {
        var c = new SqlConnection(configuration.GetConnectionString("MiniFinLedger") ?? throw new InvalidOperationException("Configure the MiniFinLedger connection string."));
        try { await c.OpenAsync(ct); using var cmd = c.CreateCommand(); cmd.CommandText = "SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON; SET CONCAT_NULL_YIELDS_NULL ON; SET QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF;"; await cmd.ExecuteNonQueryAsync(ct); return c; }
        catch { await c.DisposeAsync(); throw; }
    }
}
