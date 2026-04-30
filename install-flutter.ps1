# Flutter Installation Script for Windows
Write-Host "Installing Flutter SDK..." -ForegroundColor Green

# Create flutter directory in user profile (no admin required)
$flutterPath = "$env:USERPROFILE\flutter"
$flutterBin = "$flutterPath\bin"

# Check if Flutter already exists
if (Test-Path $flutterPath) {
    Write-Host "Flutter directory already exists at $flutterPath" -ForegroundColor Yellow
    Write-Host "Removing existing installation..." -ForegroundColor Yellow
    Remove-Item -Path $flutterPath -Recurse -Force
}

# Download Flutter SDK
$downloadUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.5-stable.zip"
$zipFile = "$env:TEMP\flutter_windows.zip"

Write-Host "Downloading Flutter SDK..." -ForegroundColor Blue
try {
    Invoke-WebRequest -Uri $downloadUrl -OutFile $zipFile -UseBasicParsing
    Write-Host "Download completed!" -ForegroundColor Green
} catch {
    Write-Host "Download failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Extract Flutter
Write-Host "Extracting Flutter SDK..." -ForegroundColor Blue
try {
    Expand-Archive -Path $zipFile -DestinationPath $env:USERPROFILE -Force
    Write-Host "Extraction completed!" -ForegroundColor Green
} catch {
    Write-Host "Extraction failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Clean up
Remove-Item -Path $zipFile -Force

# Add to PATH for current session
$env:PATH = "$flutterBin;$env:PATH"

# Add to permanent PATH
$currentPath = [Environment]::GetEnvironmentVariable("PATH", "User")
if ($currentPath -notlike "*$flutterBin*") {
    [Environment]::SetEnvironmentVariable("PATH", "$currentPath;$flutterBin", "User")
    Write-Host "Added Flutter to PATH" -ForegroundColor Green
}

Write-Host "Flutter installation completed!" -ForegroundColor Green
Write-Host "Flutter installed at: $flutterPath" -ForegroundColor Cyan
Write-Host "Please restart your terminal or run: refreshenv" -ForegroundColor Yellow

# Test Flutter installation
Write-Host "Testing Flutter installation..." -ForegroundColor Blue
& "$flutterBin\flutter.bat" --version