namespace MiniFinLedger.API.Models;

public class ReconciliationMatch
{
    public int ReconciliationMatchId { get; set; }

    public Guid ReconciliationRunId { get; set; }

    public int? BankTransactionId { get; set; }

    public int? LedgerTransactionId { get; set; }

    // Reconciliation information
    public string MatchStatus { get; set; } = string.Empty;

    public string? MatchRule { get; set; }

    public decimal? AmountDifference { get; set; }

    public int? DateDifference { get; set; }

    public string? UnmatchedReason { get; set; }

    public DateTime ReconciledAt { get; set; }

    // Exception review information
    public string ReviewStatus { get; set; } = "NotRequired";

    public string? ReviewNotes { get; set; }

    public DateTime? ReviewedAt { get; set; }
}