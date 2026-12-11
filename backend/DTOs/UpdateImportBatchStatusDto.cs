namespace MiniFinLedger.API.DTOs;

public class UpdateImportBatchStatusDto
{
    public int ImportBatchId { get; set; }

    public string Status { get; set; } = string.Empty;

    public int TotalRecords { get; set; }

    public int ValidRecords { get; set; }

    public int InvalidRecords { get; set; }

    public string? ErrorMessage { get; set; }
}