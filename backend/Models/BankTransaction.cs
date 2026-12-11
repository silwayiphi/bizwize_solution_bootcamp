namespace MiniFinLedger.API.Models;

public class BankTransaction
{
    public int BankTransactionId { get; set; }

    public int ImportBatchId { get; set; }

    // Original imported data
    public string? StatementLineId { get; set; }

    public string? RawValueDate { get; set; }

    public string? TransactionType { get; set; }

    public string? Reference { get; set; }

    public string? Description { get; set; }

    public string? RawAmount { get; set; }

    // Normalised data
    public DateTime? ValueDate { get; set; }

    public string? NormalizedReference { get; set; }

    public decimal? Amount { get; set; }

    public string? CustomerCode { get; set; }

    // Validation information
    public int SourceRowNumber { get; set; }

    public bool IsValid { get; set; }

    public string? ValidationMessage { get; set; }
}