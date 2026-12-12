namespace MiniFinLedger.API.DTOs;
public record RunRequest(int BankBatchId, int LedgerBatchId);
public record ReviewRequest(string ReviewStatus, string? ReviewNotes);
