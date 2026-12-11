namespace MiniFinLedger.API.Models;

public class LedgerTransaction
{
    public int LedgerTransactionId { get; set; }

    public int ImportBatchId { get; set; }

    // Original imported data
    public string? LedgerEntryId { get; set; }

    public string? RawPostingDate { get; set; }

    public string? InvoiceRef { get; set; }

    public string? CustomerCode { get; set; }

    public string? Narration { get; set; }

    public string? RawAmount { get; set; }

    public string? DrCr { get; set; }

    // Normalised data
    public DateTime? PostingDate { get; set; }

    public string? NormalizedReference { get; set; }

    public string? NormalizedCustomerCode { get; set; }

    public decimal? Amount { get; set; }

    // Validation information
    public int SourceRowNumber { get; set; }

    public bool IsValid { get; set; }

    public string? ValidationMessage { get; set; }
}