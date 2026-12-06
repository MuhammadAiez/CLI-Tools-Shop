# File Organizer Pro - v3.0 - ULTIMATE EDITION
# Smart Organizer | Subfolders | Date Mode | Duplicates | CSV Report | Auto Clean

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   FILE ORGANIZER PRO - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Smart | Fast | Safe | Undo Ready" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# ---------- 1. CHOOSE FOLDER ----------
Write-Host "Choose folder to organize:" -ForegroundColor White
Write-Host "1. Downloads" -ForegroundColor Yellow
Write-Host "2. Desktop" -ForegroundColor Yellow
Write-Host "3. Documents" -ForegroundColor Yellow
Write-Host "4. Pictures" -ForegroundColor Yellow
Write-Host "5. Custom Path" -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Enter number (1-5)"

switch ($choice) {
    "1" { $targetPath = "$env:USERPROFILE\Downloads" }
    "2" { $targetPath = "$env:USERPROFILE\Desktop" }
    "3" { $targetPath = "$env:USERPROFILE\Documents" }
    "4" { $targetPath = "$env:USERPROFILE\Pictures" }
    "5" { $targetPath = Read-Host "Enter full folder path" }
    default { Write-Host "Invalid choice!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }
}

if (-not (Test-Path $targetPath)) {
    Write-Host "FAILED - Folder not found!" -ForegroundColor Red
    Read-Host "Press Enter..."; exit
}

# ---------- 2. CHOOSE MODE ----------
Write-Host ""
Write-Host "Choose organize mode:" -ForegroundColor White
Write-Host "1. By Type (Photos / Videos / Documents)" -ForegroundColor Yellow
Write-Host "2. By Date (2026 / 2026-01 / 2026-02...)" -ForegroundColor Yellow
Write-Host "3. By Type + Date (Photos / 2026-01)" -ForegroundColor Yellow
Write-Host ""
$mode = Read-Host "Enter mode (1-3)"
if ($mode -notin "1","2","3") { Write-Host "Invalid mode!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

$includeSub = Read-Host "Include subfolders also? (Y/N)"
$doSub = ($includeSub -eq "Y" -or $includeSub -eq "y")

# ---------- 3. CATEGORY FUNCTION ----------
function Get-Category($ext) {
    $ext = $ext.ToLower()
    if ($ext -in ".jpg",".jpeg",".png",".gif",".bmp",".webp",".svg",".heic") { return "Photos" }
    elseif ($ext -in ".mp4",".mkv",".avi",".mov",".wmv",".webm") { return "Videos" }
    elseif ($ext -in ".mp3",".wav",".m4a",".flac",".ogg") { return "Music" }
    elseif ($ext -in ".pdf",".doc",".docx",".txt",".xls",".xlsx",".ppt",".pptx",".csv") { return "Documents" }
    elseif ($ext -in ".zip",".rar",".7z",".tar",".gz") { return "Zip-Files" }
    elseif ($ext -in ".exe",".msi",".apk") { return "Setup-Files" }
    elseif ($ext -in ".ps1",".py",".js",".html",".css",".cpp",".java",".json") { return "Code-Files" }
    else { return "Others" }
}

# ---------- 4. SCAN ----------
if ($doSub) { $files = Get-ChildItem -Path $targetPath -File -Recurse | Where-Object { $_.DirectoryName -ne $targetPath -or $true } }
else { $files = Get-ChildItem -Path $targetPath -File }

# Skip our own log files
$files = $files | Where-Object { $_.Name -notlike "organizer-*" }

Write-Host ""
Write-Host "Found $($files.Count) files to organize." -ForegroundColor Green
if ($files.Count -eq 0) { Write-Host "Folder is already clean!" -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

# Preview by category
$preview = @{}
foreach ($f in $files) { $c = Get-Category $f.Extension; if (-not $preview.ContainsKey($c)) { $preview[$c]=0 }; $preview[$c]++ }
Write-Host ""
Write-Host "----- PREVIEW -----" -ForegroundColor Cyan
foreach ($k in $preview.Keys | Sort-Object) { Write-Host "$k : $($preview[$k]) files" -ForegroundColor White }
Write-Host "-------------------" -ForegroundColor Cyan

$confirm = Read-Host "Start organizing? (Y/N)"
if ($confirm -ne "Y" -and $confirm -ne "y") { Write-Host "Cancelled." -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

# ---------- 5. ORGANIZE ----------
$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm"
$logFile = Join-Path $targetPath "organizer-undo-log.txt"
$csvFile = Join-Path $targetPath "organizer-report-$timestamp.csv"
"" | Out-File $logFile -Encoding utf8
"FileName,OldPath,NewPath,Category,SizeKB,Date" | Out-File $csvFile -Encoding utf8

$moved = 0; $skipped = 0; $dup = 0; $totalSize = 0

foreach ($file in $files) {
    $cat = Get-Category $file.Extension
    $dateFolder = $file.LastWriteTime.ToString("yyyy-MM")

    if ($mode -eq "1") { $destFolder = Join-Path $targetPath $cat }
    elseif ($mode -eq "2") { $destFolder = Join-Path $targetPath $dateFolder }
    else { $destFolder = Join-Path (Join-Path $targetPath $cat) $dateFolder }

    if (-not (Test-Path $destFolder)) { New-Item -ItemType Directory -Path $destFolder -Force | Out-Null }

    $destPath = Join-Path $destFolder $file.Name

    # Duplicate check - same file already exists with same size
    if (Test-Path $destPath) {
        $existing = Get-Item $destPath
        if ($existing.Length -eq $file.Length) {
            Write-Host "Duplicate Skipped: $($file.Name)" -ForegroundColor DarkYellow
            $dup++; continue
        }
        $i = 1
        $base = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        while (Test-Path $destPath) {
            $destPath = Join-Path $destFolder "$base ($i)$($file.Extension)"
            $i++
        }
    }

    try {
        Move-Item -Path $file.FullName -Destination $destPath -ErrorAction Stop
        "$($file.FullName)|$destPath" | Out-File $logFile -Append -Encoding utf8
        "$($file.Name),$($file.FullName),$destPath,$cat,$([math]::Round($file.Length/1KB,1)),$($file.LastWriteTime)" | Out-File $csvFile -Append -Encoding utf8
        Write-Host "Moved: $($file.Name) -> $cat" -ForegroundColor Green
        $moved++; $totalSize += $file.Length
    } catch {
        Write-Host "Skipped: $($file.Name) - File is open" -ForegroundColor Gray
        $skipped++
    }
}

# ---------- 6. CLEAN EMPTY FOLDERS ----------
$clean = Read-Host "Delete empty folders? (Y/N)"
$cleanedCount = 0
if ($clean -eq "Y" -or $clean -eq "y") {
    Get-ChildItem -Path $targetPath -Directory -Recurse | Sort-Object FullName -Descending | ForEach-Object {
        if ((Get-ChildItem $_.FullName -Force | Measure-Object).Count -eq 0) {
            Remove-Item $_.FullName -Force
            $cleanedCount++
        }
    }
}

# ---------- 7. FINAL REPORT ----------
Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  DONE! - v3.0 REPORT" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "Moved: $moved files" -ForegroundColor Green
Write-Host "Duplicates Skipped: $dup" -ForegroundColor Yellow
Write-Host "Skipped (Open): $skipped" -ForegroundColor Gray
Write-Host "Empty Folders Cleaned: $cleanedCount" -ForegroundColor Cyan
Write-Host "Total Size Organized: $([math]::Round($totalSize/1MB,2)) MB" -ForegroundColor White
Write-Host ""
Write-Host "Undo Log: organizer-undo-log.txt" -ForegroundColor Yellow
Write-Host "Excel Report: organizer-report-$timestamp.csv" -ForegroundColor Yellow
Write-Host "To Undo, run: Undo-Organizer.ps1" -ForegroundColor White
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host