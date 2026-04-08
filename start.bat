@echo off
echo Starting Inventory Management System...
echo.
echo Please make sure you have:
echo 1. SQL Server installed and running
echo 2. Created the database using Scripts/CreateDatabase.sql
echo 3. Updated the connection string in appsettings.json
echo.
pause
echo.
echo Building and starting the application...
echo.
dotnet build
echo.
echo Starting the web server...
echo The application will be available at http://localhost:5000
echo Press Ctrl+C to stop the application
echo.
dotnet run