using Microsoft.AspNetCore.Mvc;
using MiniFinLedger.API.Data;

namespace MiniFinLedger.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DatabaseHealthController : ControllerBase
{
    private readonly SqlConnectionFactory _connectionFactory;
    private readonly ILogger<DatabaseHealthController> _logger;

    public DatabaseHealthController(
        SqlConnectionFactory connectionFactory,
        ILogger<DatabaseHealthController> logger)
    {
        _connectionFactory = connectionFactory;
        _logger = logger;
    }

    [HttpGet]
    public async Task<IActionResult> CheckConnection(
        CancellationToken cancellationToken)
    {
        try
        {
            await using var connection =
                await _connectionFactory.CreateConnectionAsync(
                    cancellationToken);

            using var command = connection.CreateCommand();

            command.CommandText = "SELECT DB_NAME();";

            var databaseName =
                await command.ExecuteScalarAsync(
                    cancellationToken);

            return Ok(new
            {
                status = "Healthy",
                database = databaseName,
                message = "Database connection successful.",
                timestamp = DateTime.UtcNow
            });
        }
        catch (Exception ex)
            when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Database connection failed.");

            return StatusCode(503, new
            {
                status = "Unhealthy",
                message = "Database connection failed."
            });
        }
    }
}