# Bulk File Renamer Pro - v3.0 - ULTIMATE EDITION
# Regex | Insert | Suffix+Date+Number | Backup | CSV Report | Undo

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   BULK FILE RENAMER PRO - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Regex | Smart Combo | Backup | Report" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# ---------- 1. CHOOSE FOLDER ----------
Write-Host "Choose folder:" -ForegroundColor White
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
if (-not (Test-Path $targetPath)) { Write-Host "FAILED - Folder not found!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

# ---------- 2. FILTER + RECURSIVE + SORT ----------
Write-Host ""
Write-Host "Filter:" -ForegroundColor White
Write-Host "1. All Files | 2. Only Images | 3. Only Videos | 4. Only Documents | 5. Custom Ext" -ForegroundColor Yellow
$filter = Read-Host "Enter filter (1-5)"
$recursive = Read-Host "Include subfolders? (Y/N)"
$doRec = ($recursive -eq "Y" -or $recursive -eq "y")
if ($doRec) { $allFiles = Get-ChildItem -Path $targetPath -File -Recurse } else { $allFiles = Get-ChildItem -Path $targetPath -File }
$allFiles = $allFiles | Where-Object { $_.Name -notlike "renamer-*" -and $_.Name -notlike "*Backup*" }
if ($filter -eq "2") { $files = $allFiles | Where-Object { $_.Extension -in ".jpg",".jpeg",".png",".gif",".bmp",".webp" } }
elseif ($filter -eq "3") { $files = $allFiles | Where-Object { $_.Extension -in ".mp4",".mkv",".avi",".mov",".wmv" } }
elseif ($filter -eq "4") { $files = $allFiles | Where-Object { $_.Extension -in ".pdf",".doc",".docx",".txt",".xls",".xlsx",".ppt",".pptx" } }
elseif ($filter -eq "5") { $ce = Read-Host "Enter extension (Ex: .pdf)"; if (-not $ce.StartsWith(".")) { $ce = ".$ce" }; $files = $allFiles | Where-Object { $_.Extension -eq $ce } }
else { $files = $allFiles }

Write-Host "Found $($files.Count) files." -ForegroundColor Green
if ($files.Count -eq 0) { Write-Host "No files found!" -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

Write-Host ""
Write-Host "Sort for numbering: 1. Name A-Z | 2. Oldest First | 3. Newest First | 4. Size Small-Big" -ForegroundColor White
$sort = Read-Host "Enter sort (1-4)"
if ($sort -eq "2") { $files = $files | Sort-Object LastWriteTime }
elseif ($sort -eq "3") { $files = $files | Sort-Object LastWriteTime -Descending }
elseif ($sort -eq "4") { $files = $files | Sort-Object Length }
else { $files = $files | Sort-Object Name }

# ---------- 3. RENAME MODE ----------
Write-Host ""
Write-Host "Choose rename mode:" -ForegroundColor White
Write-Host "1. SMART COMBO - Prefix + Date + Number + Suffix (BEST)" -ForegroundColor Cyan
Write-Host "2. Prefix + Numbering" -ForegroundColor Yellow
Write-Host "3. Find & Replace" -ForegroundColor Yellow
Write-Host "4. REGEX Replace (Pro)" -ForegroundColor Yellow
Write-Host "5. Insert Text At Position" -ForegroundColor Yellow
Write-Host "6. Remove First / Last N Characters" -ForegroundColor Yellow
Write-Host "7. Add Date Before Name" -ForegroundColor Yellow
Write-Host "8. Remove Spaces / Upper / Lower / Clean Numbers" -ForegroundColor Yellow
Write-Host "9. Change Extension" -ForegroundColor Yellow
Write-Host ""
$mode = Read-Host "Enter mode (1-9)"
$newNames = @{}

if ($mode -eq "1") {
    # SMART COMBO
    $prefix = Read-Host "Prefix (Ex: Vacation) [Enter for none]"
    $useDate = Read-Host "Add Date? (Y/N)"
    $useNum = Read-Host "Add Numbering? (Y/N)"
    $suffix = Read-Host "Suffix (Ex: Edited) [Enter for none]"
    $startNum = 1; $pad = 3
    if ($useNum -eq "Y" -or $useNum -eq "y") {
        $sn = Read-Host "Start number? [Default 1]"; if ($sn -match "^\d+$") { $startNum = [int]$sn }
        $pd = Read-Host "Digits? 2=01, 3=001 [Default 3]"; if ($pd -match "^\d+$") { $pad = [int]$pd }
    }
    $dateStr = Get-Date -Format "yyyy-MM-dd"
    $num = $startNum
    foreach ($file in $files) {
        $parts = @()
        if (-not [string]::IsNullOrWhiteSpace($prefix)) { $parts += $prefix }
        if ($useDate -eq "Y" -or $useDate -eq "y") { $parts += $dateStr }
        if ($useNum -eq "Y" -or $useNum -eq "y") { $parts += $num.ToString("D$pad"); $num++ }
        if (-not [string]::IsNullOrWhiteSpace($suffix)) { $parts += $suffix }
        $newBase = ($parts -join "_")
        if ([string]::IsNullOrWhiteSpace($newBase)) { $newBase = [System.IO.Path]::GetFileNameWithoutExtension($file.Name) }
        $newNames[$file.FullName] = "$newBase$($file.Extension)"
    }
}
elseif ($mode -eq "2") {
    $prefix = Read-Host "Enter prefix"; $sn = Read-Host "Start number? [1]"; if ($sn -notmatch "^\d+$") { $sn = 1 } else { $sn = [int]$sn }
    $num = $sn; foreach ($file in $files) { $newNames[$file.FullName] = "$prefix`_$($num.ToString('000'))$($file.Extension)"; $num++ }
}
elseif ($mode -eq "3") {
    $find = Read-Host "Find text"; $replace = Read-Host "Replace with"
    foreach ($file in $files) { $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name); $newNames[$file.FullName] = "$($b -replace [regex]::Escape($find), $replace)$($file.Extension)" }
}
elseif ($mode -eq "4") {
    Write-Host "Example: Pattern 'IMG_\d+' will match IMG_123" -ForegroundColor Gray
    $pattern = Read-Host "Enter REGEX pattern"
    $replace = Read-Host "Replace with (use `$1 for group)"
    foreach ($file in $files) { $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name); try { $nb = $b -replace $pattern, $replace } catch { $nb = $b }; $newNames[$file.FullName] = "$nb$($file.Extension)" }
}
elseif ($mode -eq "5") {
    $text = Read-Host "Text to insert"; $pos = Read-Host "Position? (0 = Start, -1 = End, 3 = After 3 chars)"
    if ($pos -notmatch "^-?\d+$") { $pos = 0 } else { $pos = [int]$pos }
    foreach ($file in $files) {
        $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        if ($pos -le 0 -and $pos -ne -1) { $nb = "$text$b" }
        elseif ($pos -eq -1) { $nb = "$b$text" }
        else { if ($pos -gt $b.Length) { $pos = $b.Length }; $nb = $b.Substring(0,$pos) + $text + $b.Substring($pos) }
        $newNames[$file.FullName] = "$nb$($file.Extension)"
    }
}
elseif ($mode -eq "6") {
    $n = Read-Host "How many characters to remove?"
    $where = Read-Host "From Start (S) or End (E)?"
    if ($n -notmatch "^\d+$") { $n = 1 } else { $n = [int]$n }
    foreach ($file in $files) {
        $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        if ($where -eq "E" -or $where -eq "e") { if ($b.Length -gt $n) { $nb = $b.Substring(0, $b.Length - $n) } else { $nb = $b } }
        else { if ($b.Length -gt $n) { $nb = $b.Substring($n) } else { $nb = $b } }
        $newNames[$file.FullName] = "$nb$($file.Extension)"
    }
}
elseif ($mode -eq "7") {
    $ds = Get-Date -Format "yyyy-MM-dd"
    foreach ($file in $files) { $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name); $newNames[$file.FullName] = "$ds`_$b$($file.Extension)" }
}
elseif ($mode -eq "8") {
    $sub = Read-Host "1=Remove Spaces, 2=UPPERCASE, 3=lowercase, 4=Clean Numbers & (1)"
    foreach ($file in $files) {
        $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        if ($sub -eq "1") { $nb = $b -replace " ", "_" }
        elseif ($sub -eq "2") { $nb = $b.ToUpper() }
        elseif ($sub -eq "3") { $nb = $b.ToLower() }
        else { $nb = ($b -replace "\s*\(\d+\)","" -replace "\d+","" -replace "\s+"," ").Trim(); if ([string]::IsNullOrWhiteSpace($nb)) { $nb = "File" } }
        $newNames[$file.FullName] = "$nb$($file.Extension)"
    }
}
elseif ($mode -eq "9") {
    $ne = Read-Host "New extension (Ex: .jpg)"; if (-not $ne.StartsWith(".")) { $ne = ".$ne" }
    foreach ($file in $files) { $b = [System.IO.Path]::GetFileNameWithoutExtension($file.Name); $newNames[$file.FullName] = "$b$ne" }
}
else { Write-Host "Invalid mode!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

# ---------- 4. PREVIEW ----------
Write-Host ""
Write-Host "----- PREVIEW (First 15) -----" -ForegroundColor Cyan
$show=0; $chg=0
foreach ($k in $newNames.Keys) { $o = Split-Path $k -Leaf; $n = $newNames[$k]; if ($o -ne $n) { Write-Host "$o  ->  $n" -ForegroundColor White; $chg++; $show++; if ($show -ge 15) { break } } }
Write-Host "------------------------------" -ForegroundColor Cyan
Write-Host "Will change: $chg / $($newNames.Count)" -ForegroundColor Green
if ($chg -eq 0) { Write-Host "No changes needed!" -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }
$confirm = Read-Host "Start renaming? (Y/N)"
if ($confirm -ne "Y" -and $confirm -ne "y") { Write-Host "Cancelled." -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

# ---------- 5. BACKUP ----------
$doBackup = Read-Host "Create backup before renaming? (Y/N) - Recommended"
$backupFolder = ""
if ($doBackup -eq "Y" -or $doBackup -eq "y") {
    $ts = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $backupFolder = Join-Path $targetPath "Renamer-Backup-$ts"
    New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null
    foreach ($k in $newNames.Keys) { Copy-Item $k $backupFolder -Force -ErrorAction SilentlyContinue }
    Write-Host "Backup Created: $backupFolder" -ForegroundColor Cyan
}

# ---------- 6. RENAME + CSV ----------
$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm"
$logFile = Join-Path $targetPath "renamer-undo-log.txt"
$csvFile = Join-Path $targetPath "renamer-report-$timestamp.csv"
"" | Out-File $logFile -Encoding utf8
"OldName,NewName,OldPath,NewPath,SizeKB" | Out-File $csvFile -Encoding utf8
$renamed=0; $skipped=0
foreach ($k in $newNames.Keys) {
    $oldPath=$k; $newName=$newNames[$k]; $oldName=Split-Path $oldPath -Leaf; $parent=Split-Path $oldPath -Parent; $newPath=Join-Path $parent $newName
    if ($oldName -eq $newName) { $skipped++; continue }
    if (Test-Path $newPath) { Write-Host "Skipped: $oldName - Already exists" -ForegroundColor Gray; $skipped++; continue }
    try {
        $size = (Get-Item $oldPath).Length
        Rename-Item -Path $oldPath -NewName $newName -ErrorAction Stop
        "$newPath|$oldPath" | Out-File $logFile -Append -Encoding utf8
        "$oldName,$newName,$oldPath,$newPath,$([math]::Round($size/1KB,1))" | Out-File $csvFile -Append -Encoding utf8
        Write-Host "Renamed: $oldName -> $newName" -ForegroundColor Green; $renamed++
    } catch { Write-Host "Failed: $oldName" -ForegroundColor Red; $skipped++ }
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "DONE! Renamed: $renamed | Skipped: $skipped" -ForegroundColor Green
Write-Host "Backup: $backupFolder" -ForegroundColor Cyan
Write-Host "Report: renamer-report-$timestamp.csv" -ForegroundColor Yellow
Write-Host "Undo Log: renamer-undo-log.txt" -ForegroundColor Yellow
Write-Host "To Undo, run: Undo-Renamer.ps1" -ForegroundColor White
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host