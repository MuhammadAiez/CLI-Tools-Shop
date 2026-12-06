# Duplicate File Finder - v3.0 - ULTIMATE EDITION
# Exact Hash + Similar Name + Empty Files + Large Files + HTML Report

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   DUPLICATE FILE FINDER - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Exact + Similar | Empty | Large | HTML" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# ---------- 1. CHOOSE FOLDER ----------
Write-Host "Choose folder to scan:" -ForegroundColor White
Write-Host "1. Downloads | 2. Desktop | 3. Documents | 4. Pictures | 5. Videos | 6. Custom" -ForegroundColor Yellow
$choice = Read-Host "Enter (1-6)"
switch ($choice) {
    "1" { $targetPath = "$env:USERPROFILE\Downloads" }
    "2" { $targetPath = "$env:USERPROFILE\Desktop" }
    "3" { $targetPath = "$env:USERPROFILE\Documents" }
    "4" { $targetPath = "$env:USERPROFILE\Pictures" }
    "5" { $targetPath = "$env:USERPROFILE\Videos" }
    "6" { $targetPath = Read-Host "Enter full folder path" }
    default { Write-Host "Invalid!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }
}
if (-not (Test-Path $targetPath)) { Write-Host "FAILED - Folder not found!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

# ---------- 2. SCAN MODE ----------
Write-Host ""
Write-Host "Scan Mode:" -ForegroundColor White
Write-Host "1. FULL SCAN - Exact + Similar + Empty + Large (Best)" -ForegroundColor Cyan
Write-Host "2. Exact Duplicates Only (Hash)" -ForegroundColor Yellow
Write-Host "3. Similar Names Only (Photo, Photo (1))" -ForegroundColor Yellow
Write-Host "4. Empty Files Only (0 KB)" -ForegroundColor Yellow
Write-Host ""
$scanMode = Read-Host "Enter mode (1-4)"
if ($scanMode -notin "1","2","3","4") { $scanMode = "1" }

Write-Host "Filter: 1. All | 2. Images | 3. Videos | 4. Documents | 5. Music" -ForegroundColor White
$filter = Read-Host "Enter filter (1-5)"
$minMB = Read-Host "Min size in MB [0 = All]"
if ($minMB -notmatch "^\d+(\.\d+)?$") { $minMB = 0 } else { $minMB = [double]$minMB }
$doRec = (Read-Host "Include subfolders? (Y/N)") -match "^[Yy]$"

if ($doRec) { $all = Get-ChildItem -Path $targetPath -File -Recurse -ErrorAction SilentlyContinue } else { $all = Get-ChildItem -Path $targetPath -File }
$all = $all | Where-Object { $_.Name -notlike "duplicate-*" -and $_.Length -ge ($minMB * 1MB) }
if ($filter -eq "2") { $files = $all | Where-Object { $_.Extension -in ".jpg",".jpeg",".png",".gif",".bmp",".webp" } }
elseif ($filter -eq "3") { $files = $all | Where-Object { $_.Extension -in ".mp4",".mkv",".avi",".mov",".wmv" } }
elseif ($filter -eq "4") { $files = $all | Where-Object { $_.Extension -in ".pdf",".doc",".docx",".txt",".xls",".xlsx",".ppt",".pptx" } }
elseif ($filter -eq "5") { $files = $all | Where-Object { $_.Extension -in ".mp3",".wav",".m4a",".flac" } }
else { $files = $all }

Write-Host ""
Write-Host "Which copy to KEEP? 1. Newest | 2. Oldest | 3. Shortest Name | 4. Main Folder" -ForegroundColor White
$keepRule = Read-Host "Enter (1-4)"
if ($keepRule -notin "1","2","3","4") { $keepRule = "1" }

Write-Host ""
Write-Host "Scanning $($files.Count) files..." -ForegroundColor Green

# ---------- 3A. EMPTY FILES ----------
$emptyFiles = @()
if ($scanMode -in "1","4") {
    $emptyFiles = $files | Where-Object { $_.Length -eq 0 }
    if ($emptyFiles.Count -gt 0) {
        Write-Host ""
        Write-Host "Empty Files Found: $($emptyFiles.Count)" -ForegroundColor Yellow
        $emptyFiles | Select-Object -First 10 | ForEach-Object { Write-Host "  [EMPTY] $($_.FullName)" -ForegroundColor Gray }
    }
}

# ---------- 3B. LARGE FILES TOP 10 ----------
$largeFiles = @()
if ($scanMode -eq "1") {
    $largeFiles = $files | Sort-Object Length -Descending | Select-Object -First 10
    Write-Host ""
    Write-Host "Top 10 Largest Files:" -ForegroundColor Cyan
    foreach ($lf in $largeFiles) { Write-Host "  $([math]::Round($lf.Length/1MB,2)) MB - $($lf.Name)" -ForegroundColor White }
}

# ---------- 3C. EXACT DUPLICATES (HASH) ----------
$exactGroups = @()
if ($scanMode -in "1","2") {
    Write-Host ""
    Write-Host "Checking Exact Duplicates (Hash)..." -ForegroundColor Cyan
    $bySize = $files | Where-Object { $_.Length -gt 0 } | Group-Object Length | Where-Object { $_.Count -gt 1 }
    $checked = 0; $total = ($bySize | Measure-Object Count -Sum).Sum; if (-not $total) { $total = 1 }
    foreach ($g in $bySize) {
        $hg = @{}
        foreach ($f in $g.Group) {
            $checked++; Write-Progress -Activity "Hash Check" -Status "$checked / $total" -PercentComplete (($checked/$total)*100)
            try { $h = (Get-FileHash $f.FullName -Algorithm MD5 -ErrorAction Stop).Hash; if (-not $hg.ContainsKey($h)) { $hg[$h]=@() }; $hg[$h] += $f } catch {}
        }
        foreach ($k in $hg.Keys) { if ($hg[$k].Count -gt 1) { $exactGroups += ,$hg[$k] } }
    }
    Write-Progress -Activity "Hash Check" -Completed
    Write-Host "Exact Duplicate Groups: $($exactGroups.Count)" -ForegroundColor Green
}

# ---------- 3D. SIMILAR NAME DUPLICATES ----------
$similarGroups = @()
if ($scanMode -in "1","3") {
    Write-Host "Checking Similar Names (Photo, Photo (1), Photo_copy)..." -ForegroundColor Cyan
    # Normalize name: remove (1), _copy, - Copy, numbers
    function Get-Normalized($name) {
        $b = [System.IO.Path]::GetFileNameWithoutExtension($name)
        $b = $b -replace "\s*\(\d+\)","" -replace "\s*-\s*Copy.*$","" -replace "_copy.*$","" -replace "\s+copy.*$","" -replace "\s+\d+$",""
        return $b.Trim().ToLower() + [System.IO.Path]::GetExtension($name).ToLower()
    }
    $byNorm = $files | Group-Object { Get-Normalized $_.Name } | Where-Object { $_.Count -gt 1 }
    foreach ($g in $byNorm) {
        # Skip if already in exact groups (same files)
        $isExact = $false
        foreach ($eg in $exactGroups) { if (($eg.FullName | Sort-Object) -join "," -eq ($g.Group.FullName | Sort-Object) -join ",") { $isExact = $true } }
        if (-not $isExact) { $similarGroups += ,$g.Group }
    }
    Write-Host "Similar Name Groups: $($similarGroups.Count)" -ForegroundColor Green
}

# ---------- 4. COMBINE + APPLY KEEP RULE ----------
function Sort-Keep($group) {
    if ($keepRule -eq "1") { return $group | Sort-Object LastWriteTime -Descending }
    elseif ($keepRule -eq "2") { return $group | Sort-Object LastWriteTime }
    elseif ($keepRule -eq "3") { return $group | Sort-Object { $_.Name.Length } }
    else { return $group | Sort-Object { $_.DirectoryName.Length } }
}

$allDupGroups = @()
foreach ($g in $exactGroups) { $allDupGroups += ,@{ Type="EXACT"; Files=(Sort-Keep $g) } }
foreach ($g in $similarGroups) { $allDupGroups += ,@{ Type="SIMILAR"; Files=(Sort-Keep $g) } }

if ($allDupGroups.Count -eq 0 -and $emptyFiles.Count -eq 0) {
    Write-Host ""
    Write-Host "Perfect! No duplicates or empty files found!" -ForegroundColor Green
    Read-Host "Press Enter..."
    exit
}

$totalWaste = 0; $totalDup = 0
Write-Host ""
Write-Host "===== RESULTS =====" -ForegroundColor Red
$gn = 1
foreach ($item in $allDupGroups) {
    $grp = $item.Files
    Write-Host ""
    Write-Host "Group $gn [$($item.Type)] - $($grp.Count) copies - $([math]::Round($grp[0].Length/1KB,1)) KB" -ForegroundColor Yellow
    Write-Host "  [KEEP] $($grp[0].FullName)" -ForegroundColor Green
    foreach ($f in $grp[1..($grp.Count-1)]) { Write-Host "  [DUP ] $($f.FullName)" -ForegroundColor Gray }
    $totalWaste += ($grp[0].Length * ($grp.Count - 1)); $totalDup += ($grp.Count - 1); $gn++
}

Write-Host ""
Write-Host "Total Duplicate Files: $totalDup | Wasted: $([math]::Round($totalWaste/1MB,2)) MB | Empty: $($emptyFiles.Count)" -ForegroundColor White
Write-Host ""

# ---------- 5. ACTION ----------
Write-Host "What to do?" -ForegroundColor White
Write-Host "1. Just Report (HTML + CSV)" -ForegroundColor Yellow
Write-Host "2. Move Duplicates to 'Duplicates' Folder (SAFE)" -ForegroundColor Yellow
Write-Host "3. Move to Recycle Bin (Recoverable)" -ForegroundColor Yellow
Write-Host "4. Delete Permanently - AUTO" -ForegroundColor Yellow
Write-Host "5. Delete Empty Files Only" -ForegroundColor Yellow
Write-Host ""
$action = Read-Host "Enter (1-5)"

$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm"
$csvFile = Join-Path $targetPath "duplicate-report-$timestamp.csv"
$htmlFile = Join-Path $targetPath "duplicate-report-$timestamp.html"
"Group,Type,Action,KeptFile,DuplicateFile,SizeMB" | Out-File $csvFile -Encoding utf8

# HTML Header
$html = "<html><head><title>Duplicate Report</title><style>body{font-family:Arial;padding:20px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:8px}th{background:#222;color:#fff} .keep{color:green} .dup{color:red}</style></head><body><h1>Duplicate File Finder v3.0 Report</h1><p>Folder: $targetPath | Date: $timestamp | Wasted: $([math]::Round($totalWaste/1MB,2)) MB</p><table><tr><th>Group</th><th>Type</th><th>Action</th><th>File</th><th>Size</th></tr>"
$handled = 0; $freed = 0; $gn = 1
foreach ($item in $allDupGroups) {
    $grp = $item.Files; $keep = $grp[0]
    $html += "<tr><td>$gn</td><td>$($item.Type)</td><td>KEEP</td><td class='keep'>$($keep.FullName)</td><td>$([math]::Round($keep.Length/1MB,2)) MB</td></tr>"
    foreach ($dup in $grp[1..($grp.Count-1)]) {
        $act = "Report Only"
        if ($action -eq "2") {
            $df = Join-Path $targetPath "Duplicates"; if (-not (Test-Path $df)) { New-Item -ItemType Directory -Path $df -Force | Out-Null }
            $dest = Join-Path $df $dup.Name; $i=1; while (Test-Path $dest) { $dest = Join-Path $df "$([System.IO.Path]::GetFileNameWithoutExtension($dup.Name)) ($i)$($dup.Extension)"; $i++ }
            try { Move-Item $dup.FullName $dest -Force; $act="Moved"; $handled++; $freed+=$dup.Length; Write-Host "Moved: $($dup.Name)" -ForegroundColor Green } catch { $act="Failed" }
        }
        elseif ($action -eq "3") {
            # Recycle Bin via Shell
            try { Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($dup.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin'); $act="Recycle Bin"; $handled++; $freed+=$dup.Length; Write-Host "Recycled: $($dup.Name)" -ForegroundColor Yellow } catch { $act="Failed" }
        }
        elseif ($action -eq "4") {
            try { Remove-Item $dup.FullName -Force; $act="Deleted"; $handled++; $freed+=$dup.Length; Write-Host "Deleted: $($dup.Name)" -ForegroundColor Red } catch { $act="Failed" }
        }
        $html += "<tr><td>$gn</td><td>$($item.Type)</td><td>$act</td><td class='dup'>$($dup.FullName)</td><td>$([math]::Round($dup.Length/1MB,2)) MB</td></tr>"
        "$gn,$($item.Type),$act,$($keep.FullName),$($dup.FullName),$([math]::Round($dup.Length/1MB,2))" | Out-File $csvFile -Append -Encoding utf8
    }
    $gn++
}
# Empty files action
if ($action -in "1","5" -or $action -eq "5") {
    foreach ($ef in $emptyFiles) {
        if ($action -eq "5") { try { Remove-Item $ef.FullName -Force; $handled++; Write-Host "Deleted Empty: $($ef.Name)" -ForegroundColor Red } catch {} }
        $html += "<tr><td>-</td><td>EMPTY</td><td>Empty File</td><td>$($ef.FullName)</td><td>0 KB</td></tr>"
    }
}
$html += "</table><p>Total Handled: $handled | Freed: $([math]::Round($freed/1MB,2)) MB</p></body></html>"
$html | Out-File $htmlFile -Encoding utf8

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "DONE! Handled: $handled | Freed: $([math]::Round($freed/1MB,2)) MB" -ForegroundColor Green
Write-Host "CSV: duplicate-report-$timestamp.csv" -ForegroundColor Yellow
Write-Host "HTML: duplicate-report-$timestamp.html - Double click to open in browser" -ForegroundColor Yellow
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host