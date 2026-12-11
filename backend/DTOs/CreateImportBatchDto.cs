namespace MiniFinLedger.API.DTOs;

public class CreateImportBatchDto
{
    public string FileName { get; set; } = string.Empty;

    public string FileType { get; set; } = string.Empty;

    public string SourceType { get; set; } = string.Empty;

    public string FileHash { get; set; } = string.Empty;

    public long FileSizeBytes { get; set; }
}