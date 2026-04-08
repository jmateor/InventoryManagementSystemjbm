Write-Host "Starting Inventory Management System..." -ForegroundColor Green
Write-Host ""
Write-Host "Please make sure you have:" -ForegroundColor Yellow
Write-Host "1. SQL Server installed and running"
Write-Host "2. Created the database using Scripts/CreateDatabase.sql"
Write-Host "3. Updated the connection string in appsettings.json"
Write-Host ""
Write-Host "Press any key to continue..." -ForegroundColor Cyan
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

Write-Host ""
Write-Host "Building and starting the application..." -ForegroundColor Green
Write-Host ""

# Build the application
dotnet build

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "Starting the web server..." -ForegroundColor Green
    Write-Host "The application will be available at http://localhost:5000" -ForegroundColor Cyan
    Write-Host "Press Ctrl+C to stop the application" -ForegroundColor Yellow
    Write-Host ""

    # Start the application
    dotnet run
} else {
    Write-Host "Build failed. Please check the errors above." -ForegroundColor Red
}