using MiniFinLedger.API.Data;
using MiniFinLedger.API.Interfaces;
using MiniFinLedger.API.Repositories;
var builder = WebApplication.CreateBuilder(args);

// Add services to the container.

builder.Services.AddControllers();
// Learn more about configuring Swagger/OpenAPI at https://aka.ms/aspnetcore/swashbuckle
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddSingleton<IImportBatchRepository, ImportBatchRepository>();
builder.Services.AddSwaggerGen();
builder.Services.AddScoped<
    IImportBatchRepository,
    ImportBatchRepository>();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();

app.UseAuthorization();

app.MapControllers();

app.Run();
