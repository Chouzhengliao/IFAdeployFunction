# IFAdeployFunction

# IFA 財務會計管理系統 - 部署系統使用說明書

**版本：** 2.0  
**更新日期：** 2026-03-13  
**適用對象：** 系統管理員、部署人員

---

## 目錄

1. [系統概述](#系統概述)
2. [環境需求](#環境需求)
3. [環境設定檔管理](#環境設定檔管理)
4. [部署流程](#部署流程)
5. [執行方式](#執行方式)
6. [操作步驟](#操作步驟)
7. [故障排除](#故障排除)
8. [附錄](#附錄)

---

## 系統概述

IFA 部署系統是一套自動化建置與打包工具，提供以下功能：

- ✅ **後端自動建置**：ASP.NET Core 8.0 專案編譯與發行
- ✅ **前端自動建置**：React + Vite 專案建置與優化
- ✅ **環境設定切換**：支援多個部署目標環境快速切換
- ✅ **自動打包壓縮**：產生時間戳記命名的部署壓縮檔
- ✅ **部署資訊記錄**：自動產生部署資訊文件

### 系統架構

```
IFA/
├── run_deploy.ps1                    ← 主要執行入口（推薦）
├── deploy_and_package_fixed.ps1      ← 核心部署腳本
├── environments/                      ← 環境設定檔目錄
│   ├── local.env                     ← 本機開發環境
│   ├── nthurc-test.env               ← 住都測試機-公司
│   ├── nthurc-prod.env               ← 住都正式機
│   ├── ntcam-prod.env                ← 美術館正式機
│   ├── ntcam-test.env                ← 美術館測試機
│   ├── ntcam-test-local.env          ← 美術館測試機-公司
│   ├── tsidc.env                     ← 台灣運動產業發展中心
│   └── README.md                     ← 環境設定說明
├── backend/                           ← 後端專案目錄
└── frontend/                          ← 前端專案目錄
    └── .env                          ← 當前使用的環境設定（自動產生）
```

---

## 環境需求

### 必要軟體

| 軟體 | 版本需求 | 用途 |
|------|----------|------|
| PowerShell | 5.1 或以上 / PowerShell 7+ | 執行部署腳本 |
| .NET SDK | 8.0 或以上 | 後端建置 |
| Node.js | 18.0 或以上 | 前端建置 |
| npm | 9.0 或以上 | 前端套件管理 |

### 檢查方式

```powershell
# 檢查 PowerShell 版本
$PSVersionTable

# 檢查 .NET SDK
dotnet --version

# 檢查 Node.js 與 npm
node --version
npm --version
```

### 權限需求

- PowerShell 執行原則必須允許執行腳本
- 對 IFA 目錄具有讀寫權限
- 對後端部署目標目錄具有寫入權限（若有指定）

---

## 環境設定檔管理

### 設定檔位置

所有環境設定檔集中存放於 `environments/` 目錄。

### 設定檔格式

每個 `.env` 檔案包含：

```env
# 環境名稱（中文描述，顯示於選單）
VITE_BASEURL=https://api.example.com
VITE_BACKENDVERSION=netCore
VITE_ENTRA_TENANT_ID=your-tenant-id
VITE_ENTRA_CLIENT_ID=your-client-id
VITE_ENTRA_REDIRECT_URI=https://your-redirect-uri/
```

**重要欄位說明：**

- **第一行註解**：`# 環境名稱`，會顯示在環境選擇選單中
- **VITE_BASEURL**：後端 API 基礎網址（最重要）
- **VITE_BACKENDVERSION**：後端版本識別（通常為 `netCore`）
- **VITE_ENTRA_***：Azure AD 認證相關設定

### 目前可用環境

| 編號 | 環境名稱 | API 網址 | 用途 |
|------|----------|----------|------|
| 1 | 本機開發環境 | `https://localhost:44324` | 本地開發測試 |
| 2 | 美術館正式機 | `https://fas.ntcart.museum:8443` | 正式環境 |
| 3 | 美術館測試機(公司) | `http://192.168.101.91:8780` | 內部測試 |
| 4 | 美術館測試機 | `https://fas.ntcart.museum:8552` | 外部測試 |
| 5 | 住都正式機 | `https://nthurcerpapi.ksi.com.tw` | 正式環境 |
| 6 | 住都測試機-公司 | `https://nthurcacc.ksi.com.tw:8030` | 內部測試 |
| 7 | 台灣運動產業發展中心 | `https://ifatsidcapi.ksi.com.tw` | 正式環境 |

### 新增環境設定

1. 進入 `environments/` 目錄
2. 複製現有的 `.env` 檔案作為範本
3. 命名格式建議：`<組織>-<環境>.env`（例如：`neworg-prod.env`）
4. 修改內容：
   - 第一行註解改為中文顯示名稱
   - 更新 `VITE_BASEURL` 為目標 API 網址
   - 更新 Azure AD 相關設定
5. 儲存檔案為 **UTF-8 編碼**

範例：

```env
# 新組織正式機
VITE_BASEURL=https://neworg-api.example.com
VITE_BACKENDVERSION=netCore
VITE_ENTRA_TENANT_ID=new-tenant-id
VITE_ENTRA_CLIENT_ID=new-client-id
VITE_ENTRA_REDIRECT_URI=https://neworg.example.com/
```

---

## 部署流程

### 完整流程圖

```
開始
  ↓
1. 執行 run_deploy.ps1
  ↓
2. 設定 UTF-8 編碼
  ↓
3. 檢查後端專案路徑
  ↓
4. 建置後端（dotnet publish）
  ↓
5. 部署後端到目標目錄（可選）
  ↓
6. 顯示環境選擇選單 ← 【新功能】
  ↓
7. 使用者選擇環境
  ↓
8. 複製 .env 到 frontend/（自動備份）
  ↓
9. 建置前端（npm run build）
  ↓
10. 複製 web.config 到 dist/
  ↓
11. 建立壓縮檔 IFA_<時間戳>.zip
  ↓
12. 產生 Deploy_Info.txt
  ↓
13. 清理暫存目錄
  ↓
完成
```

### 流程說明

#### 步驟 1-2：環境初始化
- 設定 PowerShell 控制台為 UTF-8 編碼
- 確保中文字元正確顯示

#### 步驟 3-5：後端建置
- 檢查 `backend/FN_IFA.csproj` 是否存在
- 執行 `dotnet publish -c Release`
- **注意**：`appsettings*.json` 會從輸出中移除（安全考量）
- 若指定 `-BackendTarget` 參數，會複製到目標目錄

#### 步驟 6-8：環境設定
- 掃描 `environments/` 目錄所有 `.env` 檔
- 讀取第一行註解作為顯示名稱
- 使用者選擇後：
  - 自動備份當前 `frontend/.env` → `frontend/.env.backup`
  - 複製選定的環境設定到 `frontend/.env`
  - 顯示設定內容供確認

#### 步驟 9-10：前端建置
- 執行 `npm install`（確保套件完整）
- 執行 `npm run build`（使用新的 .env）
- 複製 IIS URL Rewrite 設定（`web.config`）

#### 步驟 11-12：打包與記錄
- 建立 `Backend/` 和 `Frontend/` 資料夾結構
- 壓縮為 `IFA_<YYYYMMDD_HHmmss>.zip`
- 產生部署資訊文件，包含：
  - 部署時間
  - 建置路徑
  - 選擇的環境
  - API 網址

#### 步驟 13：清理
- 刪除暫存目錄
- 保留壓縮檔與部署資訊

---

## 執行方式

### 方式一：使用包裝腳本（推薦）⭐

**最簡單且推薦的方式**，自動處理編碼問題。

```powershell
# 在 IFA 目錄下執行
.\run_deploy.ps1
```

**優點：**
- ✅ 自動設定 UTF-8 編碼（中文正常顯示）
- ✅ 語法最簡潔
- ✅ 自動轉發所有參數
- ✅ 執行結束後恢復原始編碼

### 方式二：直接執行主腳本

```powershell
.\deploy_and_package_fixed.ps1
```

**注意：** 若 PowerShell 終端機未設定 UTF-8，中文可能顯示為亂碼。

### 方式三：指定參數執行

```powershell
.\run_deploy.ps1 `
  -BackendPath "D:\workspace_Net\Git\IFA\backend" `
  -FrontendPath "D:\workspace_Net\Git\IFA\frontend" `
  -BackendTarget "D:\IIS\IFA_BACKEND" `
  -PackageOutput "D:\workspace_Net\Git\IFA"
```

**可用參數：**

| 參數 | 預設值 | 說明 |
|------|--------|------|
| `BackendPath` | `$PSScriptRoot\backend` | 後端專案路徑 |
| `FrontendPath` | `$PSScriptRoot\frontend` | 前端專案路徑 |
| `BackendTarget` | `""` (不部署) | 後端部署目標路徑 |
| `PackageOutput` | `$PSScriptRoot` | 壓縮檔輸出路徑 |

### 方式四：從其他目錄執行

```powershell
# 從任意位置執行（使用絕對路徑）
D:\workspace_Net\Git\IFA\run_deploy.ps1
```

---

## 操作步驟

### 標準部署流程

#### 步驟 1：開啟 PowerShell

- **Windows 11/10**：按 `Win + X`，選擇「Windows PowerShell」或「終端機」
- **VS Code**：按 `` Ctrl + ` ``（開啟內建終端）

#### 步驟 2：切換到 IFA 目錄

```powershell
cd D:\workspace_Net\Git\IFA
```

#### 步驟 3：執行部署腳本

```powershell
.\run_deploy.ps1
```

#### 步驟 4：選擇環境

畫面會顯示：

```
已設定 UTF-8 編碼

=== 可用的環境設定 ===
  [1] 本機開發環境 (https://localhost:44324)
  [2] 美術館正式機 (https://fas.ntcart.museum:8443)
  [3] 美術館測試機(公司) (http://192.168.101.91:8780)
  [4] 美術館測試機 (https://fas.ntcart.museum:8552)
  [5] 住都正式機 (https://nthurcerpapi.ksi.com.tw)
  [6] 住都測試機-公司 (https://nthurcacc.ksi.com.tw:8030)
  [7] 台灣運動產業發展中心 (https://ifatsidcapi.ksi.com.tw)
  [0] 跳過（不更改目前設定）

請選擇環境設定 (0-7):
```

**輸入對應數字**，例如：

- 輸入 `2` → 選擇美術館正式機
- 輸入 `0` → 跳過環境選擇，使用當前設定

#### 步驟 5：確認環境設定

系統會顯示選擇的環境設定內容：

```
=== 選擇的環境設定內容 ===
VITE_BASEURL=https://fas.ntcart.museum:8443
VITE_BACKENDVERSION=netCore
VITE_ENTRA_TENANT_ID=...
VITE_ENTRA_CLIENT_ID=...
VITE_ENTRA_REDIRECT_URI=...
=============================
```

**檢查 `VITE_BASEURL` 是否正確**。

#### 步驟 6：等待建置完成

腳本會自動執行以下步驟（無需手動介入）：

1. ✅ 後端建置（約 30-60 秒）
2. ✅ 前端安裝套件（首次約 2-3 分鐘，後續較快）
3. ✅ 前端建置（約 15-30 秒）
4. ✅ 打包壓縮（約 5-10 秒）

#### 步驟 7：檢查輸出

建置完成後，會在 IFA 目錄下產生：

```
IFA/
├── IFA_20260313_143025.zip        ← 部署壓縮檔
└── Deploy_Info_20260313_143025.txt ← 部署資訊
```

#### 步驟 8：驗證壓縮檔內容

解壓縮 `IFA_<時間戳>.zip`，確認目錄結構：

```
IFA_20260313_143025/
├── Backend/                       ← 後端發行檔
│   ├── FN_IFA.dll
│   ├── FN_IFA.exe
│   ├── web.config
│   └── ... (其他 DLL 與資源)
└── Frontend/                      ← 前端建置檔
    ├── index.html
    ├── web.config
    └── assets/
        ├── index-<hash>.js
        └── index-<hash>.css
```

#### 步驟 9：部署到目標伺服器

1. 將壓縮檔上傳到目標伺服器
2. 解壓縮
3. **後端部署**（IIS）：
   - 將 `Backend/` 內容複製到 IIS 網站目錄
   - **手動設定 `appsettings.json`**（包含資料庫連線字串、JWT 金鑰等）
   - 重新啟動應用程式集區
4. **前端部署**（IIS）：
   - 將 `Frontend/` 內容複製到 IIS 網站目錄
   - 確認 `web.config` 存在（用於 URL Rewrite）

---

## 故障排除

### 問題 1：中文字元顯示為亂碼（???、□□□）

**現象：**
```
=== ??? ===
  [1] ????????? (https://localhost:44324)
```

**原因：** PowerShell 編碼未設定為 UTF-8

**解決方案：**

✅ **方案 A：使用 run_deploy.ps1（推薦）**
```powershell
.\run_deploy.ps1
```

✅ **方案 B：手動設定編碼**
```powershell
chcp 65001
.\deploy_and_package_fixed.ps1
```

✅ **方案 C：檢查 PowerShell 版本**
```powershell
$PSVersionTable
# 若版本低於 5.1，建議升級到 PowerShell 7
```

✅ **方案 D：確認檔案編碼**
- 在 VS Code 中開啟 `deploy_and_package_fixed.ps1`
- 檢查右下角狀態列顯示「UTF-8 with BOM」
- 若不是，點選編碼 → 選擇「透過編碼儲存」→ 選擇「UTF-8 with BOM」

---

### 問題 2：找不到 dotnet 或 npm 命令

**錯誤訊息：**
```
dotnet : 無法辨識 'dotnet' 詞彙是否為 Cmdlet、函數、指令檔...
```

**原因：** 未安裝 .NET SDK 或 Node.js，或環境變數未設定

**解決方案：**

1. **檢查是否已安裝：**
   ```powershell
   dotnet --version  # 應顯示 8.0.x
   node --version    # 應顯示 18.x 或以上
   npm --version     # 應顯示 9.x 或以上
   ```

2. **若未安裝，請下載並安裝：**
   - .NET SDK 8.0：https://dotnet.microsoft.com/download
   - Node.js LTS：https://nodejs.org/

3. **安裝後重新啟動 PowerShell**

---

### 問題 3：權限不足，無法執行腳本

**錯誤訊息：**
```
無法載入檔案 run_deploy.ps1，因為這個系統上已停用指令碼執行。
```

**原因：** PowerShell 執行原則限制

**解決方案：**

```powershell
# 方案 A：暫時允許執行（推薦）
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# 方案 B：使用參數執行
powershell -ExecutionPolicy Bypass -File ".\run_deploy.ps1"

# 方案 C：永久變更（需要管理員權限）
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

### 問題 4：後端建置失敗

**錯誤訊息：**
```
錯誤 MSB4019: 找不到匯入的專案 "..." 
```

**原因：** 專案檔或相依套件問題

**解決方案：**

```powershell
# 1. 清理建置暫存
cd backend
dotnet clean

# 2. 還原套件
dotnet restore

# 3. 重新建置
dotnet build

# 4. 檢查是否有套件版本衝突
dotnet list package --vulnerable
```

---

### 問題 5：前端建置失敗

**錯誤訊息：**
```
Module not found: Error: Can't resolve '...'
```

**原因：** npm 套件未正確安裝或版本不相容

**解決方案：**

```powershell
# 1. 刪除舊的套件與快取
cd frontend
Remove-Item node_modules -Recurse -Force
Remove-Item package-lock.json -Force

# 2. 清除 npm 快取
npm cache clean --force

# 3. 重新安裝套件
npm install

# 4. 嘗試手動建置
npm run build
```

---

### 問題 6：環境選項不顯示或為空

**現象：** 執行腳本後沒有顯示環境選單

**原因：** `environments/` 目錄中沒有 `.env` 檔案

**解決方案：**

```powershell
# 檢查 environments 目錄
Get-ChildItem environments\*.env

# 若沒有檔案，請參考「新增環境設定」章節建立
```

---

### 問題 7：選擇環境後 API 仍然指向錯誤位置

**原因：** 前端已建置的快取未清除

**解決方案：**

```powershell
# 1. 刪除前端建置輸出
Remove-Item frontend\dist -Recurse -Force

# 2. 確認 .env 內容正確
Get-Content frontend\.env

# 3. 重新執行部署
.\run_deploy.ps1
```

---

### 問題 8：壓縮檔無法開啟或損毀

**原因：** 建置過程中斷或磁碟空間不足

**解決方案：**

1. **檢查磁碟空間：**
   ```powershell
   Get-PSDrive C
   ```

2. **刪除舊的建置暫存：**
   ```powershell
   Remove-Item backend\bin\Release -Recurse -Force
   Remove-Item backend\obj -Recurse -Force
   Remove-Item frontend\dist -Recurse -Force
   ```

3. **重新執行部署**

---

## 附錄

### A. 參數完整說明

#### run_deploy.ps1

**語法：**
```powershell
.\run_deploy.ps1 [[-BackendPath] <string>] [[-FrontendPath] <string>] 
                 [[-BackendTarget] <string>] [[-PackageOutput] <string>]
```

**參數：**

| 參數名稱 | 類型 | 必填 | 預設值 | 說明 |
|----------|------|------|--------|------|
| BackendPath | String | 否 | `$PSScriptRoot\backend` | 後端專案目錄的絕對路徑 |
| FrontendPath | String | 否 | `$PSScriptRoot\frontend` | 前端專案目錄的絕對路徑 |
| BackendTarget | String | 否 | `""` | 後端部署目標目錄（空字串表示不部署） |
| PackageOutput | String | 否 | `$PSScriptRoot` | 壓縮檔與部署資訊輸出路徑 |

**範例：**

```powershell
# 範例 1：使用預設參數（最常用）
.\run_deploy.ps1

# 範例 2：自訂所有路徑
.\run_deploy.ps1 `
  -BackendPath "C:\Projects\IFA\backend" `
  -FrontendPath "C:\Projects\IFA\frontend" `
  -BackendTarget "C:\inetpub\wwwroot\IFA_API" `
  -PackageOutput "C:\Deployments"

# 範例 3：只更改輸出路徑
.\run_deploy.ps1 -PackageOutput "D:\Releases"
```

---

### B. 環境設定檔範本

**完整範本（environments/template.env）：**

```env
# 環境顯示名稱（中文）
VITE_BASEURL=https://api.example.com
VITE_BACKENDVERSION=netCore
VITE_ENTRA_TENANT_ID=00000000-0000-0000-0000-000000000000
VITE_ENTRA_CLIENT_ID=00000000-0000-0000-0000-000000000000
VITE_ENTRA_REDIRECT_URI=https://app.example.com/
```

**欄位說明：**

- **第一行註解**：`#` 開頭，中文環境名稱，會顯示在選單中
- **VITE_BASEURL**：後端 API 根網址（含協定與埠號）
  - 開發環境：`https://localhost:44324`
  - 正式環境：`https://api.domain.com`
- **VITE_BACKENDVERSION**：固定為 `netCore`
- **VITE_ENTRA_TENANT_ID**：Azure AD 租用戶 ID（GUID 格式）
- **VITE_ENTRA_CLIENT_ID**：Azure AD 應用程式 ID（GUID 格式）
- **VITE_ENTRA_REDIRECT_URI**：認證後重新導向網址

---

### C. 建置產出說明

#### 後端建置產出（Backend/）

```
Backend/
├── FN_IFA.dll                     # 主程式組件
├── FN_IFA.exe                     # 可執行檔（自我託管模式）
├── FN_IFA.deps.json               # 相依性清單
├── FN_IFA.runtimeconfig.json      # 執行階段設定
├── web.config                     # IIS 設定檔
├── appsettings.json               # ❌ 已移除（安全考量）
├── CfgFile/                       # 設定檔目錄
├── Libraries/                     # KSIKernel 函式庫
├── Reports/                       # FastReport 範本
└── wwwroot/                       # 靜態資源
```

**重要：** `appsettings.json` 和 `appsettings.Development.json` **不會包含在壓縮檔中**，必須在目標伺服器手動建立，包含：
- 資料庫連線字串（AES 加密）
- JWT 金鑰
- CORS 設定

#### 前端建置產出（Frontend/）

```
Frontend/
├── index.html                     # 入口 HTML
├── web.config                     # IIS URL Rewrite 規則
└── assets/                        # 編譯後的 JS/CSS/圖片
    ├── index-a1b2c3d4.js          # 主程式（含 hash）
    ├── index-e5f6g7h8.css         # 樣式（含 hash）
    └── logo-i9j0k1l2.png          # 靜態資源
```

---

### D. 常用指令速查

```powershell
# === 環境檢查 ===
# 檢查 PowerShell 版本
$PSVersionTable

# 檢查 .NET SDK
dotnet --version
dotnet --list-sdks

# 檢查 Node.js 和 npm
node --version
npm --version

# === 部署操作 ===
# 標準部署（推薦）
.\run_deploy.ps1

# 直接執行主腳本
.\deploy_and_package_fixed.ps1

# 檢視環境設定檔
Get-ChildItem environments\*.env | ForEach-Object { 
    Write-Host $_.Name -ForegroundColor Green
    Get-Content $_.FullName -First 1
}

# 檢視當前前端環境
Get-Content frontend\.env

# === 清理操作 ===
# 清除後端建置暫存
Remove-Item backend\bin -Recurse -Force
Remove-Item backend\obj -Recurse -Force

# 清除前端建置暫存
Remove-Item frontend\dist -Recurse -Force
Remove-Item frontend\node_modules -Recurse -Force

# 清除所有舊的部署壓縮檔（保留最新 3 個）
Get-ChildItem IFA_*.zip | 
    Sort-Object LastWriteTime -Descending | 
    Select-Object -Skip 3 | 
    Remove-Item

# === 故障排除 ===
# 設定 UTF-8 編碼
chcp 65001
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# 允許執行腳本
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# 還原 npm 套件
cd frontend
npm ci  # 使用 package-lock.json 確保版本一致

# 測試後端編譯
cd backend
dotnet build --configuration Release

# 測試前端建置
cd frontend
npm run build
```

---

### E. 版本歷史

| 版本 | 日期 | 更新內容 |
|------|------|----------|
| 2.0 | 2026-03-13 | - 新增環境設定檔管理功能<br>- 新增 `run_deploy.ps1` UTF-8 包裝腳本<br>- 所有介面中文化<br>- 環境選單從 .env 註解讀取顯示名稱 |
| 1.0 | 2025-XX-XX | - 初始版本<br>- 後端與前端自動建置<br>- 自動打包壓縮 |

---

### F. 聯絡資訊

**技術支援：**
- 專案儲存庫：`D:\workspace_Net\Git\IFA`
- 更多說明文件：
  - 後端：`backend\.github\copilot-instructions.md`
  - 前端：`frontend\.github\copilot-instructions.md`
  - 環境設定：`environments\README.md`

---

### G. 安全注意事項

1. ✅ **絕對不要將 `appsettings.json` 包含在版本控制中**
   - 包含敏感資訊（資料庫密碼、JWT 金鑰）
   - 已在 `.gitignore` 中排除

2. ✅ **`environments/` 目錄的 `.env` 檔案不應包含敏感資訊**
   - 只包含前端設定（API 網址、Azure AD ID）
   - Azure AD ID 不是機密資訊（Client Secret 才是）

3. ✅ **後端設定檔需在目標伺服器手動建立**
   - 每個環境使用不同的資料庫連線字串
   - 每個環境使用不同的 JWT 金鑰
   - 連線字串必須使用 AES 加密

4. ✅ **部署壓縮檔的處理**
   - 透過安全通道傳輸（SFTP、VPN）
   - 解壓後立即刪除壓縮檔
   - 不要上傳至公開位置

5. ✅ **執行腳本前確認**
   - 檢查選擇的環境是否正確
   - 確認 `VITE_BASEURL` 指向正確的 API
   - 避免將測試機設定部署到正式機

---

## 結語

本說明書涵蓋了 IFA 部署系統的完整使用流程。若遇到未說明的問題，請檢查：

1. PowerShell 錯誤訊息（紅色文字）
2. `Deploy_Info_<時間戳>.txt` 檔案
3. 後端建置日誌：`backend\bin\Release\net8.0\publish\`
4. 前端建置日誌：`frontend\dist\`

**建議首次使用時：**
- 先選擇「本機開發環境」測試流程
- 確認壓縮檔內容正確後，再部署到正式環境
- 保留部署資訊檔案以備查

**祝部署順利！** 🚀
