using System.Globalization;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using ClosedXML.Excel;
using CsvHelper;
using MiniFinLedger.API.Data;
using MiniFinLedger.API.Models;
namespace MiniFinLedger.API.Services;
public sealed class FileImportService(LedgerRepository repository)
{
    public async Task<int> ImportAsync(IFormFile file, string source, CancellationToken ct)
    {
        if (source is not ("Bank" or "Ledger")) throw new ArgumentException("Source must be Bank or Ledger.");
        if (file.Length is <= 0 or > 20_000_000) throw new ArgumentException("File must be between 1 byte and 20 MB.");
        var ext = Path.GetExtension(file.FileName).ToUpperInvariant();
        if (ext is not (".CSV" or ".XLSX")) throw new ArgumentException("Only CSV and XLSX are accepted.");
        using var stream = new MemoryStream(); await file.CopyToAsync(stream, ct);
        var hash = Convert.ToHexString(SHA256.HashData(stream.ToArray())); stream.Position = 0;
        var required = source == "Bank" ? new[]{"StatementLineId","ValueDate","TransactionType","Reference","Description","Amount"} : new[]{"LedgerEntryId","PostingDate","CustomerCode","InvoiceRef","Narration","DrCr","Amount"};
        var rows = new List<SourceRow>();
        void Add(string[] headers, string[] values) {
            ct.ThrowIfCancellationRequested(); if (rows.Count >= 100000) throw new ArgumentException("Maximum 100,000 records.");
            if (headers.Length != values.Length) throw new ArgumentException("Row column count differs from header.");
            var d = headers.Select((h,i)=>(h,i)).ToDictionary(x=>x.h,x=>values[x.i],StringComparer.OrdinalIgnoreCase);
            rows.Add(Normalize(d, source, rows.Count+2));
        }
        void Check(string[] h) { if (h.Distinct(StringComparer.OrdinalIgnoreCase).Count()!=h.Length || required.Any(x=>!h.Contains(x,StringComparer.OrdinalIgnoreCase))) throw new ArgumentException("Missing or duplicate required headers."); }
        if(ext==".CSV") { using var text = new StreamReader(stream); using var csv = new CsvReader(text,CultureInfo.InvariantCulture); if(!csv.Read()) throw new ArgumentException("Empty file."); csv.ReadHeader(); var h=csv.HeaderRecord!.Select(x=>x.Trim()).ToArray(); Check(h); while(csv.Read()) Add(h,csv.Parser.Record!); }
        else { using var book=new XLWorkbook(stream); var sheet=book.Worksheet(1); var last=sheet.LastRowUsed()?.RowNumber()??0; var width=sheet.LastColumnUsed()?.ColumnNumber()??0; if(width>100 || last>100001 || last<1) throw new ArgumentException("Invalid worksheet dimensions."); var h=Enumerable.Range(1,width).Select(i=>sheet.Cell(1,i).GetString().Trim()).ToArray(); Check(h); for(int r=2;r<=last;r++) Add(h,Enumerable.Range(1,width).Select(i=>sheet.Cell(r,i).DataType==XLDataType.DateTime?sheet.Cell(r,i).GetDateTime().ToString("yyyy-MM-dd"):sheet.Cell(r,i).GetString()).ToArray()); }
        if(rows.Count==0) throw new ArgumentException("No data rows.");
        return await repository.ImportAsync(Path.GetFileName(file.FileName),ext[1..],source,hash,file.Length,rows,ct);
    }
    static SourceRow Normalize(Dictionary<string,string> d,string source,int row)
    {
        bool bank=source=="Bank"; string V(string k)=>d[k]; string? N(string? s)=>string.IsNullOrWhiteSpace(s)?null:s.Trim().ToUpperInvariant();
        var id=V(bank?"StatementLineId":"LedgerEntryId"); var rawDate=V(bank?"ValueDate":"PostingDate"); var reference=V(bank?"Reference":"InvoiceRef"); var desc=V(bank?"Description":"Narration"); var raw=V("Amount"); var direction=V(bank?"TransactionType":"DrCr"); var rawCustomer=bank?null:V("CustomerCode");
        var customer=bank?N(Regex.Match(desc,@"\bCUST-\d+\b",RegexOptions.IgnoreCase).Value):N(rawCustomer);
        var errors=new List<string>(); DateTime? date=DateTime.TryParseExact(rawDate.Trim(),new[]{"yyyy-MM-dd","yyyy/MM/dd"},CultureInfo.InvariantCulture,DateTimeStyles.None,out var dt)?dt:null;
        var amountText=Regex.Replace(raw.Trim(),@"^R\s*","",RegexOptions.IgnoreCase); decimal? amount=Regex.IsMatch(amountText,@"^[+-]?(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d{1,2})?$") && decimal.TryParse(amountText,NumberStyles.Number,CultureInfo.InvariantCulture,out var a)&&Math.Abs(a)<10000000000000000m?a:null;
        if(string.IsNullOrWhiteSpace(id)) errors.Add("Missing identifier"); if(date is null) errors.Add("Invalid date"); if(amount is null) errors.Add("Invalid amount");
        if(id.Length>50||rawDate.Length>50||reference.Length>100||desc.Length>500||raw.Length>50||direction.Length>(bank?50:20)||(rawCustomer?.Length??0)>50||(customer?.Length??0)>50) throw new ArgumentException($"Row {row} exceeds database field limits; file rejected without truncation.");
        return new(row,id,rawDate,reference,desc,raw,direction,rawCustomer,date,N(reference),amount,customer,errors.Count==0,errors.Count==0?null:string.Join("; ",errors));
    }
}
