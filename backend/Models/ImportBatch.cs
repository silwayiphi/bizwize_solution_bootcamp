namespace MiniFinLedger.API.Models;

public class ImportBatch
{
    public int ImportBatchId { get; set; }

    public string FileName { get; set; } = string.Empty;

    public string FileType { get; set; } = string.Empty;

    public string SourceType { get; set; } = string.Empty;

    public string FileHash { get; set; } = string.Empty;

    public long FileSizeBytes { get; set; }

    public DateTime ImportedAt { get; set; }

    public int TotalRecords { get; set; }

    public int ValidRecords { get; set; }

    public int InvalidRecords { get; set; }

    public string Status { get; set; } = "Pending";

    public string? ErrorMessage { get; set; }
}