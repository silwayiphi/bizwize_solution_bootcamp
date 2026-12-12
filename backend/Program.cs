using MiniFinLedger.API.Data;
using MiniFinLedger.API.Services;
var builder = WebApplication.CreateBuilder(args);
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddScoped<LedgerRepository>();
builder.Services.AddScoped<FileImportService>();
builder.Services.AddScoped<ReconciliationService>();
builder.Services.AddCors(o => o.AddPolicy("LocalReact", p => p.WithOrigins("http://localhost:5173").AllowAnyHeader().AllowAnyMethod()));
var app = builder.Build();
app.UseExceptionHandler(a => a.Run(async c => { c.Response.StatusCode = 500; await c.Response.WriteAsJsonAsync(new { message = "Operation failed; inspect server logs." }); }));
if (app.Environment.IsDevelopment()) { app.UseSwagger(); app.UseSwaggerUI(); app.UseCors("LocalReact"); }
app.MapControllers();
app.Run();
