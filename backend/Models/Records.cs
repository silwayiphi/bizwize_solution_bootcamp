namespace MiniFinLedger.API.Models;
public record SourceRow(int Row, string? Id, string? RawDate, string? Reference, string? Description, string? RawAmount, string? Direction, string? RawCustomer, DateTime? Date, string? NormalizedReference, decimal? Amount, string? Customer, bool IsValid, string? Error);
public record Candidate(int Id, string? Reference, decimal? Amount, DateTime? Date, string? Customer, string? Direction, bool Valid, string? Error);
public record Match(int? BankId, int? LedgerId, string Status, string? Rule, decimal? Difference, int? Days, string? Reason);
