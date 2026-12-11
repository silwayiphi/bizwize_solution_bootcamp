using Microsoft.AspNetCore.Mvc;
using MiniFinLedger.API.DTOs;
using MiniFinLedger.API.Interfaces;

namespace MiniFinLedger.API.Controllers;

[ApiController]
[Route("api/ImportBatches")]
public class ImportBatchController : ControllerBase
{
    private readonly IImportBatchRepository _repository;

    private readonly ILogger<ImportBatchController> _logger;

    public ImportBatchController(
        IImportBatchRepository repository,
        ILogger<ImportBatchController> logger)
    {
        _repository = repository;
        _logger = logger;
    }

    [HttpGet]
    [ProducesResponseType(
        typeof(IReadOnlyList<ImportBatchDto>), 200)]
    [ProducesResponseType(400)]
    [ProducesResponseType(500)]
    public async Task<IActionResult> GetImportBatches(
        [FromQuery] string? sourceType,
        [FromQuery] string? status,
        CancellationToken cancellationToken)
    {
        // Validate source type
        if (sourceType is not null &&
            sourceType is not ("Bank" or "Ledger"))
        {
            return BadRequest(new
            {
                message = "Source type must be Bank or Ledger."
            });
        }

        // Validate import status
        if (status is not null &&
            status is not (
                "Pending" or
                "Processing" or
                "Completed" or
                "Failed"))
        {
            return BadRequest(new
            {
                message = "Invalid import batch status."
            });
        }

        try
        {
            var batches = await _repository.GetAllAsync(
                sourceType,
                status,
                cancellationToken);

            return Ok(batches);
        }
        catch (Exception ex)
            when (ex is not OperationCanceledException)
        {
            _logger.LogError(
                ex,
                "Failed to retrieve import batches.");

            return StatusCode(500, new
            {
                message = "Failed to retrieve import batches."
            });
        }
    }
}