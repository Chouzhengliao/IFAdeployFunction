# IFA Deploy Wrapper Script
# This script sets up proper UTF-8 encoding before running the main deploy script

# Set UTF-8 encoding for the console
$CurrentEncoding = [Console]::OutputEncoding
try {
    # Change console code page to UTF-8
    $null = cmd /c "chcp 65001 2>&1"
    
    # Set PowerShell encoding
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
    
    Write-Host "已設定 UTF-8 編碼" -ForegroundColor Green
    Write-Host ""
    
    # Run the main deploy script with all passed arguments
    & "$PSScriptRoot\deploy_and_package_fixed.ps1" @args
    
} finally {
    # Restore original encoding
    [Console]::OutputEncoding = $CurrentEncoding
}
