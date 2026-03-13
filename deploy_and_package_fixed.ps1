# IFA Frontend/Backend Deploy and Package Script
# Author: GitHub Copilot
# Date: 2025-09-16
# Function: Deploy both frontend and backend and package them into a compressed file

param(
    [string]$BackendPath = "D:\workspace_Net\Git\IFA\backend",
    [string]$FrontendPath = "D:\workspace_Net\Git\IFA\frontend",
    [string]$BackendTarget = "D:\IIS\IFA_BACKEND",
    [string]$FrontendTarget = "D:\workspace_Net\Git\IFA\frontend\dist",
    [string]$PackageOutput = "D:\workspace_Net\Git\IFA"
)

# Set console encoding to UTF-8 to display Chinese characters correctly
# Note: Save this file as UTF-8 with BOM for best results
$OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8

# Function: Output timestamped log
function Write-Log {
    param($Message, $Color = "White")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] $Message" -ForegroundColor $Color
}

# Function: Check if path exists
function Test-PathExists {
    param($Path, $Description)
    if (!(Test-Path $Path)) {
        Write-Log "Error: $Description path does not exist: $Path" "Red"
        return $false
    }
    return $true
}

# Start deployment process
Write-Log "=== IFA Frontend/Backend Deploy and Package Process Started ===" "Cyan"

# 1. Check necessary paths
Write-Log "Checking necessary paths..." "Yellow"
if (!(Test-PathExists $BackendPath "Backend project")) { exit 1 }
if (!(Test-PathExists $FrontendPath "Frontend project")) { exit 1 }

# 2. Deploy backend
Write-Log "Starting backend deployment..." "Green"
try {
    Set-Location $BackendPath
    Write-Log "Switched to backend directory: $BackendPath" "Gray"
    
    # Clean target directory
    if (Test-Path $BackendTarget) {
        Write-Log "Cleaning backend target directory..." "Yellow"
        Remove-Item "$BackendTarget\*" -Recurse -Force -Exclude "appsettings*.json"
    }
    
    # Execute backend publish
    Write-Log "Executing dotnet publish..." "Gray"
    dotnet publish --configuration Release --output $BackendTarget --verbosity quiet
    
    if ($LASTEXITCODE -eq 0) {
        Write-Log "Backend deployment completed!" "Green"
    } else {
        Write-Log "Backend deployment failed!" "Red"
        exit 1
    }
    
    # Remove appsettings related files
    Write-Log "Removing appsettings related files..." "Yellow"
    Get-ChildItem -Path $BackendTarget -Name "appsettings*.json" | ForEach-Object {
        $fullPath = Join-Path $BackendTarget $_
        Remove-Item $fullPath -Force
        Write-Log "Removed: $_" "Gray"
    }
    
} catch {
    Write-Log "Error occurred during backend deployment: $($_.Exception.Message)" "Red"
    exit 1
}

# 3. Select frontend environment configuration
Write-Log "選擇前端環境設定..." "Green"
try {
    # Define environments folder path
    $envFolder = Join-Path (Split-Path $BackendPath -Parent) "environments"
    
    # Check if environments folder exists
    if (!(Test-Path $envFolder)) {
        Write-Log "警告: 找不到 environments 資料夾於 $envFolder" "Yellow"
        Write-Log "正在建立 environments 資料夾..." "Yellow"
        New-Item -ItemType Directory -Path $envFolder -Force | Out-Null
        Write-Log "請新增 .env 檔案至: $envFolder" "Yellow"
        Write-Log "使用現有的 frontend/.env 檔案" "Green"
    } else {
        # Scan for available .env files in environments folder
        $envFiles = Get-ChildItem -Path $envFolder -Filter "*.env"
        
        if ($envFiles.Count -eq 0) {
            Write-Log "警告: 在 environments 資料夾中找不到 .env 檔案" "Yellow"
            Write-Log "使用現有的 frontend/.env 檔案" "Green"
        } else {
            Write-Log "`n=== 可用的環境設定 ===" "Cyan"
            Write-Host ""
            
            # Display menu
            $envOptions = @()
            $index = 1
            
            foreach ($file in $envFiles) {
                $envName = $file.BaseName
                
                # Read first line to get description from comment
                $firstLine = Get-Content $file.FullName -First 1
                $displayName = $envName  # Default to file name
                
                # If first line is a comment, use it as display name
                if ($firstLine -match "^\s*#\s*(.+)") {
                    $displayName = $matches[1].Trim()
                }
                
                $envOptions += @{
                    Index = $index
                    Name = $envName
                    DisplayName = $displayName
                    File = $file.FullName
                }
                
                # Read VITE_BASEURL from file for display
                $baseUrl = Get-Content $file.FullName | Where-Object { $_ -match "VITE_BASEURL" } | Select-Object -First 1
                if ($baseUrl) {
                    $baseUrl = ($baseUrl -replace "VITE_BASEURL\s*=\s*", "").Trim('"').Trim()
                    Write-Host "  [$index] $displayName" -ForegroundColor Yellow -NoNewline
                    Write-Host " ($baseUrl)" -ForegroundColor Gray
                } else {
                    Write-Host "  [$index] $displayName" -ForegroundColor Yellow
                }
                $index++
            }
            
            # Add option to use current .env
            Write-Host "  [0] 使用目前的 frontend/.env (不變更)" -ForegroundColor Gray
            Write-Host ""
            
            # Get user selection
            $selection = Read-Host "請選擇環境設定 (0-$($envFiles.Count))"
            
            if ($selection -eq "0") {
                Write-Log "使用目前的 frontend/.env 檔案" "Green"
            } elseif ([int]$selection -ge 1 -and [int]$selection -le $envFiles.Count) {
                $selectedEnv = $envOptions[$selection - 1]
                $sourceEnvFile = $selectedEnv.File
                $targetEnvFile = Join-Path $FrontendPath ".env"
                
                # Backup current .env
                $backupEnvFile = Join-Path $FrontendPath ".env.backup"
                if (Test-Path $targetEnvFile) {
                    Copy-Item $targetEnvFile $backupEnvFile -Force
                    Write-Log "已備份目前的 frontend/.env 至 .env.backup" "Gray"
                }
                
                # Copy selected .env template from environments folder to frontend
                Copy-Item $sourceEnvFile $targetEnvFile -Force
                Write-Log "已套用環境: $($selectedEnv.Name)" "Green"
                Write-Log "來源: $sourceEnvFile" "Gray"
                Write-Log "目標: $targetEnvFile" "Gray"
                
                # Display content
                Write-Log "`n環境設定內容:" "Cyan"
                Get-Content $targetEnvFile | ForEach-Object {
                    if ($_ -notmatch "^\s*#" -and $_ -match "\S") {
                        Write-Host "  $_" -ForegroundColor Gray
                    }
                }
                Write-Host ""
            } else {
                Write-Log "選擇無效，使用目前的 frontend/.env" "Yellow"
            }
        }
    }
    
} catch {
    Write-Log "環境選擇時發生錯誤: $($_.Exception.Message)" "Red"
    exit 1
}

# 4. Deploy frontend
Write-Log "Starting frontend deployment..." "Green"
try {
    Set-Location $FrontendPath
    Write-Log "Switched to frontend directory: $FrontendPath" "Gray"
    
    # Install frontend dependencies
    Write-Log "Installing frontend dependencies..." "Yellow"
    npm install
    
    if ($LASTEXITCODE -ne 0) {
        Write-Log "npm install failed!" "Red"
        exit 1
    }
    Write-Log "Frontend dependencies installed successfully!" "Green"
    
    # Clean dist directory
    if (Test-Path $FrontendTarget) {
        Write-Log "Cleaning frontend target directory..." "Yellow"
        Remove-Item "$FrontendTarget\*" -Recurse -Force
    }
    
    # Execute frontend build
    Write-Log "Executing npm run build..." "Gray"
    npm run build
    
    if ($LASTEXITCODE -eq 0) {
        Write-Log "Frontend build completed!" "Green"
        
        # Copy web.config to dist directory
        $webConfigSource = Join-Path $FrontendPath "web.config"
        $webConfigTarget = Join-Path $FrontendTarget "web.config"
        if (Test-Path $webConfigSource) {
            Copy-Item $webConfigSource $webConfigTarget -Force
            Write-Log "Copied web.config to publish directory" "Green"
        } else {
            Write-Log "Warning: web.config file not found at $webConfigSource" "Yellow"
        }
    } else {
        Write-Log "Frontend build failed!" "Red"
        exit 1
    }
    
} catch {
    Write-Log "Error occurred during frontend build: $($_.Exception.Message)" "Red"
    exit 1
}

# 5. Create compressed file
Write-Log "Starting compressed file creation..." "Green"
try {
    # Generate timestamp
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $zipFileName = "IFA_$timestamp.zip"
    $zipPath = Join-Path $PackageOutput $zipFileName
    
    # Create temporary directory to organize files
    $tempDir = Join-Path $env:TEMP "IFA_Package_$timestamp"
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
    
    # Copy backend files to temporary directory
    $backendTempPath = Join-Path $tempDir "Backend"
    Write-Log "Copying backend files to temporary directory..." "Gray"
    New-Item -ItemType Directory -Path $backendTempPath -Force | Out-Null
    if (!(Test-Path $BackendTarget)) {
        throw "Backend target directory does not exist: $BackendTarget"
    }
    Copy-Item -Path "$BackendTarget\*" -Destination $backendTempPath -Recurse -Force
    $backendFileCount = (Get-ChildItem $backendTempPath -Recurse).Count
    Write-Log "Copied backend files: $backendFileCount files" "Gray"
    
    # Copy frontend files to temporary directory
    $frontendTempPath = Join-Path $tempDir "Frontend"
    Write-Log "Copying frontend files to temporary directory..." "Gray"
    New-Item -ItemType Directory -Path $frontendTempPath -Force | Out-Null
    if (!(Test-Path $FrontendTarget)) {
        throw "Frontend target directory does not exist: $FrontendTarget"
    }
    Copy-Item -Path "$FrontendTarget\*" -Destination $frontendTempPath -Recurse -Force
    $frontendFileCount = (Get-ChildItem $frontendTempPath -Recurse).Count
    Write-Log "Copied frontend files: $frontendFileCount files" "Gray"
    
    # Create version information file
    $publishTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $versionInfo = "IFA Deploy Information`r`n"
    $versionInfo += "=====================`r`n"
    $versionInfo += "Deploy Time: $publishTime`r`n"
    $versionInfo += "Backend Version: BACKEND_V3.0`r`n"
    $versionInfo += "Frontend Version: FRONTEND_V3.0`r`n"
    $versionInfo += "Deploy Targets:`r`n"
    $versionInfo += "  Backend: $BackendTarget (appsettings*.json removed)`r`n"
    $versionInfo += "  Frontend: $FrontendTarget (includes web.config)`r`n"
    $versionInfo += "`r`nFile Structure:`r`n"
    $versionInfo += "  Backend/     (Backend deploy files)`r`n"
    $versionInfo += "  Frontend/    (Frontend build files + web.config)`r`n"
    $versionInfo += "`r`nNotes:`r`n"
    $versionInfo += "  Backend appsettings files removed, configure per environment`r`n"
    $versionInfo += "  Frontend files are production build with IIS URL Rewrite config`r`n"
    $versionInfo += "  web.config includes React routing URL Rewrite rules for IIS`r`n"
    $versionInfo += "  Ensure target server environment meets requirements`r`n"
    
    $versionInfo | Out-File -FilePath (Join-Path $tempDir "Deploy_Info.txt") -Encoding UTF8
    
    # Create compressed file
    Write-Log "Creating compressed file: $zipFileName" "Gray"
    Compress-Archive -Path "$tempDir\*" -DestinationPath $zipPath -Force
    
    # Clean temporary directory
    Remove-Item -Path $tempDir -Recurse -Force
    
    Write-Log "Compressed file created: $zipPath" "Green"
    
    # Display file size
    $fileSize = (Get-Item $zipPath).Length
    $fileSizeMB = [math]::Round($fileSize / 1MB, 2)
    Write-Log "File size: $fileSizeMB MB" "Cyan"
    
} catch {
    Write-Log "Error occurred during compressed file creation: $($_.Exception.Message)" "Red"
    exit 1
}

# 6. Display summary information
Write-Log "=== Deploy Complete Summary ===" "Cyan"
Write-Log "Success Backend deploy path: $BackendTarget" "Green"
Write-Log "Success Frontend deploy path: $FrontendTarget" "Green"  
Write-Log "Success Compressed file path: $zipPath" "Green"
Write-Log "Success Removed backend appsettings files" "Green"

# Ask whether to open file explorer
$openExplorer = Read-Host "Open file explorer to view results? (Y/N)"
if ($openExplorer -eq "Y" -or $openExplorer -eq "y") {
    Start-Process "explorer.exe" -ArgumentList "/select,`"$zipPath`""
}

Write-Log "=== All Operations Completed ===" "Cyan"