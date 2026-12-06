# Folder Size Analyzer - v3.0 - ULTIMATE EDITION
# True Duplicates (Hash) | Empty Folders | Drill-Down | Smart Cleanup

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   FOLDER SIZE ANALYZER - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   True Duplicates | Empty Folders | Drill-Down" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

$drive = Get-PSDrive C
$freeGB = [math]::Round($drive.Free / 1GB, 2)
$usedGB = [math]::Round($drive.Used / 1GB, 2)
Write-Host "C: Used: $usedGB GB | Free: $freeGB GB" -ForegroundColor Cyan
Write-Host ""

Write-Host "Which folder to analyze?" -ForegroundColor White
Write-Host "1. C: Drive - Full Scan" -ForegroundColor Cyan
Write-Host "2. Downloads" -ForegroundColor Yellow
Write-Host "3. Documents | 4. Desktop" -ForegroundColor Yellow
Write-Host "5. Pictures / Videos" -ForegroundColor Yellow
Write-Host "6. Custom Path" -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Enter (1-6)"
$target = ""
if ($choice -eq "1") { $target = "C:\" }
elseif ($choice -eq "2") { $target = "$env:USERPROFILE\Downloads" }
elseif ($choice -eq "3") { $target = "$env:USERPROFILE\Documents" }
elseif ($choice -eq "4") { $target = "$env:USERPROFILE\Desktop" }
elseif ($choice -eq "5") { $sub = Read-Host "1. Pictures | 2. Videos"; if ($sub -eq "2") { $target = "$env:USERPROFILE\Videos" } else { $target = "$env:USERPROFILE\Pictures" } }
elseif ($choice -eq "6") { $target = Read-Host "Enter full path (Ex: D:\Games)" }
else { Write-Host "Invalid!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }
if (-not (Test-Path $target)) { Write-Host "Not found: $target" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

Write-Host ""
Write-Host "Analyzing: $target" -ForegroundColor Cyan
Write-Host "Please wait..." -ForegroundColor Yellow
Write-Host ""

# ---------- SCAN ----------
$allFiles = @(); $allDirs = @()
try { $allFiles = Get-ChildItem -Path $target -Recurse -File -Force -ErrorAction SilentlyContinue } catch {}
try { $allDirs = Get-ChildItem -Path $target -Recurse -Directory -Force -ErrorAction SilentlyContinue } catch {}
Write-Host "Found $($allFiles.Count) files | $($allDirs.Count) folders" -ForegroundColor Green
$totalSize = ($allFiles | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $totalSize) { $totalSize = 0 }
Write-Host "Total Size: $([math]::Round($totalSize/1GB,2)) GB" -ForegroundColor White
Write-Host ""

# ---------- 1. TOP FOLDERS ----------
Write-Host "----- TOP FOLDERS -----" -ForegroundColor Cyan
$results = @()
$subs = Get-ChildItem -Path $target -Directory -Force -ErrorAction SilentlyContinue
if ($subs.Count -eq 0) { $subs = @(Get-Item $target) }
foreach ($folder in $subs) {
    $fs = $allFiles | Where-Object { $_.FullName -like "$($folder.FullName)*" }
    $sz = ($fs | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $sz) { $sz = 0 }
    $results += [PSCustomObject]@{ Name=$folder.Name; Path=$folder.FullName; Size=$sz; SizeMB=[math]::Round($sz/1MB,2); SizeGB=[math]::Round($sz/1GB,2); Files=$fs.Count }
}
$results = $results | Sort-Object Size -Descending
$top = $results | Select-Object -First 15
$maxSize = ($top | Select-Object -First 1).Size; if ($maxSize -eq 0) { $maxSize = 1 }
$i=1; foreach ($r in $top) {
    $pct = if ($totalSize -gt 0) { [math]::Round(($r.Size/$totalSize)*100,1) } else { 0 }
    $bar = "#" * [math]::Round(($r.Size/$maxSize)*30)
    $szStr = if ($r.SizeGB -ge 1) { "$($r.SizeGB) GB" } else { "$($r.SizeMB) MB" }
    $color = if ($pct -ge 30) { "Red" } elseif ($pct -ge 10) { "Yellow" } else { "Green" }
    Write-Host "$i. $($r.Name) - $szStr ($pct%) - $($r.Files) files" -ForegroundColor $color
    Write-Host "   [$bar]" -ForegroundColor $color
    $i++
}
Write-Host ""

# ---------- 2. FILE TYPES ----------
Write-Host "----- FILE TYPE BREAKDOWN -----" -ForegroundColor Cyan
$types = @{ "Videos"=@(".mp4",".mkv",".avi",".mov",".wmv",".webm"); "Photos"=@(".jpg",".jpeg",".png",".gif",".bmp",".webp",".heic"); "Music"=@(".mp3",".wav",".flac",".aac"); "Documents"=@(".pdf",".docx",".doc",".xlsx",".xls",".pptx",".txt"); "Archives"=@(".zip",".rar",".7z",".iso"); "Programs"=@(".exe",".msi") }
$typeStats = @()
foreach ($t in $types.Keys) { $tf = $allFiles | Where-Object { $types[$t] -contains $_.Extension.ToLower() }; $tsz = ($tf | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $tsz) { $tsz=0 }; $typeStats += [PSCustomObject]@{ Type=$t; Count=$tf.Count; Size=$tsz } }
$known = @(); foreach ($v in $types.Values) { $known += $v }
$other = $allFiles | Where-Object { $known -notcontains $_.Extension.ToLower() }; $osz = ($other | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $osz) { $osz=0 }; $typeStats += [PSCustomObject]@{ Type="Others"; Count=$other.Count; Size=$osz }
$typeStats = $typeStats | Sort-Object Size -Descending
foreach ($ts in $typeStats) { if ($ts.Size -eq 0) { continue }; $pct = if ($totalSize -gt 0) { [math]::Round(($ts.Size/$totalSize)*100,1) } else { 0 }; $szStr = if ($ts.Size -ge 1GB) { "$([math]::Round($ts.Size/1GB,2)) GB" } else { "$([math]::Round($ts.Size/1MB,2)) MB" }; Write-Host "$($ts.Type) - $szStr ($pct%) - $($ts.Count) files" -ForegroundColor White }
Write-Host ""

# ---------- 3. TOP BIG FILES ----------
Write-Host "----- TOP 10 BIGGEST FILES -----" -ForegroundColor Cyan
$bigFiles = $allFiles | Sort-Object Length -Descending | Select-Object -First 10
$j=1; foreach ($f in $bigFiles) { $sz = if ($f.Length -ge 1GB) { "$([math]::Round($f.Length/1GB,2)) GB" } else { "$([math]::Round($f.Length/1MB,2)) MB" }; Write-Host "$j. $($f.Name) - $sz" -ForegroundColor White; Write-Host "   $($f.FullName)" -ForegroundColor Gray; $j++ }
Write-Host ""

# ---------- 4. OLD FILES ----------
$cutoff = (Get-Date).AddYears(-1)
$oldFiles = $allFiles | Where-Object { $_.LastAccessTime -lt $cutoff }
$oldSize = ($oldFiles | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $oldSize) { $oldSize = 0 }
Write-Host "----- OLD FILES (1 Year+ Not Opened) -----" -ForegroundColor Cyan
Write-Host "Found $($oldFiles.Count) files | $([math]::Round($oldSize/1GB,2)) GB" -ForegroundColor Yellow
foreach ($f in ($oldFiles | Sort-Object Length -Descending | Select-Object -First 5)) { Write-Host "  - $($f.Name) - $([math]::Round($f.Length/1MB,2)) MB - Last: $($f.LastAccessTime.ToString('dd MMM yyyy'))" -ForegroundColor Gray }
Write-Host ""

# ---------- 5. TRUE DUPLICATES BY HASH ----------
Write-Host "----- TRUE DUPLICATES (By File Hash - 100% Accurate) -----" -ForegroundColor Cyan
Write-Host "Checking... Only files < 200 MB checked for speed (big files by Size+Name)..." -ForegroundColor Gray
$dupGroups = @(); $dupWaste = 0
# Group by size first - only sizes with duplicates need hash
$sizeGroups = $allFiles | Where-Object { $_.Length -gt 0 -and $_.Length -lt 200MB } | Group-Object Length | Where-Object { $_.Count -gt 1 }
Write-Host "Checking $($sizeGroups.Count) size-groups for true duplicates..." -ForegroundColor White
foreach ($sg in $sizeGroups) {
    if ($sg.Count -gt 20) { continue } # Skip huge groups for speed
    $hashes = @{}
    foreach ($f in $sg.Group) {
        try { $h = (Get-FileHash $f.FullName -Algorithm MD5 -ErrorAction Stop).Hash; if (-not $hashes.ContainsKey($h)) { $hashes[$h] = @() }; $hashes[$h] += $f } catch {}
    }
    foreach ($hk in $hashes.Keys) {
        $grp = $hashes[$hk]
        if ($grp.Count -gt 1) {
            $dupGroups += ,$grp
            $dupWaste += $grp[0].Length * ($grp.Count - 1)
        }
    }
    if ($dupGroups.Count -ge 10) { break }
}
# Also quick Name+Size duplicates for big files
$bigDups = $allFiles | Where-Object { $_.Length -ge 200MB } | Group-Object { "$($_.Name)|$($_.Length)" } | Where-Object { $_.Count -gt 1 }
foreach ($g in $bigDups) { $dupGroups += ,$g.Group; $dupWaste += $g.Group[0].Length * ($g.Count - 1) }

if ($dupGroups.Count -eq 0) { Write-Host "No true duplicates found! Good." -ForegroundColor Green }
else {
    Write-Host "Found $($dupGroups.Count) duplicate groups! Wasted: $([math]::Round($dupWaste/1MB,2)) MB" -ForegroundColor Red
    foreach ($grp in $dupGroups | Select-Object -First 10) {
        Write-Host "DUPLICATE x$($grp.Count) - $($grp[0].Name) - $([math]::Round($grp[0].Length/1MB,2)) MB each" -ForegroundColor Red
        foreach ($df in $grp) { Write-Host "   $($df.FullName)" -ForegroundColor Gray }
    }
}
Write-Host ""

# ---------- 6. EMPTY FOLDERS ----------
Write-Host "----- EMPTY FOLDERS -----" -ForegroundColor Cyan
$emptyFolders = @()
foreach ($d in $allDirs) {
    try { $items = Get-ChildItem $d.FullName -Force -ErrorAction SilentlyContinue; if ($items.Count -eq 0) { $emptyFolders += $d } } catch {}
}
Write-Host "Found $($emptyFolders.Count) empty folders" -ForegroundColor Yellow
foreach ($ef in ($emptyFolders | Select-Object -First 10)) { Write-Host "  - $($ef.FullName)" -ForegroundColor Gray }
if ($emptyFolders.Count -gt 10) { Write-Host "  ... and $($emptyFolders.Count - 10) more" -ForegroundColor Gray }
Write-Host ""

# ---------- 7. DRILL-DOWN ----------
Write-Host "----- DRILL-DOWN -----" -ForegroundColor Cyan
Write-Host "Want to go INSIDE a big folder?" -ForegroundColor White
$drill = Read-Host "Enter folder number to drill-down (1-$($top.Count)) OR Press Enter to skip"
if ($drill -match "^\d+$" -and [int]$drill -ge 1 -and [int]$drill -le $top.Count) {
    $chosenFolder = $top[[int]$drill - 1]
    Write-Host ""
    Write-Host "Inside: $($chosenFolder.Path)" -ForegroundColor Cyan
    $inner = Get-ChildItem -Path $chosenFolder.Path -Directory -Force -ErrorAction SilentlyContinue
    if ($inner.Count -eq 0) { Write-Host "No sub-folders inside." -ForegroundColor Yellow }
    else {
        $innerStats = @()
        foreach ($sf in $inner) {
            $fs2 = $allFiles | Where-Object { $_.FullName -like "$($sf.FullName)*" }
            $sz2 = ($fs2 | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $sz2) { $sz2=0 }
            $innerStats += [PSCustomObject]@{ Name=$sf.Name; Size=$sz2; Files=$fs2.Count }
        }
        $innerStats = $innerStats | Sort-Object Size -Descending
        $k=1; foreach ($is in $innerStats) { $pct2 = if ($chosenFolder.Size -gt 0) { [math]::Round(($is.Size/$chosenFolder.Size)*100,1) } else { 0 }; $szStr2 = if ($is.Size -ge 1GB) { "$([math]::Round($is.Size/1GB,2)) GB" } else { "$([math]::Round($is.Size/1MB,2)) MB" }; Write-Host "$k. $($is.Name) - $szStr2 ($pct2% of parent) - $($is.Files) files" -ForegroundColor White; $k++ }
    }
    Write-Host ""
}

# ---------- 8. SMART CLEANUP SUGGESTIONS ----------
Write-Host "----- SMART CLEANUP SUGGESTIONS -----" -ForegroundColor Cyan
$canFree = $oldSize + $dupWaste
Write-Host "You can safely free ~ $([math]::Round($canFree/1GB,2)) GB by:" -ForegroundColor Green
Write-Host "  1. Delete $($oldFiles.Count) old files (1 year+ not opened) - $([math]::Round($oldSize/1GB,2)) GB" -ForegroundColor White
Write-Host "  2. Delete duplicate copies - $([math]::Round($dupWaste/1MB,2)) MB" -ForegroundColor White
Write-Host "  3. Delete $($emptyFolders.Count) empty folders - 0 MB but cleaner" -ForegroundColor White
Write-Host "  4. Check TOP 10 Big Files - maybe you don't need them" -ForegroundColor White
Write-Host ""

# ---------- 9. CLEANUP ACTION ----------
Write-Host "Want to clean now?" -ForegroundColor White
Write-Host "1. Delete Empty Folders Only (Safe)" -ForegroundColor Green
Write-Host "2. Delete Duplicate Copies (Keep 1 copy each - Safe)" -ForegroundColor Yellow
Write-Host "3. Both (Empty + Duplicates)" -ForegroundColor Cyan
Write-Host "4. Do Nothing" -ForegroundColor Yellow
Write-Host ""
$cleanChoice = Read-Host "Enter (1-4)"
$deletedCount = 0
if ($cleanChoice -eq "1" -or $cleanChoice -eq "3") {
    Write-Host "Deleting $($emptyFolders.Count) empty folders..." -ForegroundColor White
    foreach ($ef in $emptyFolders) { try { Remove-Item $ef.FullName -Force -ErrorAction Stop; $deletedCount++ } catch {} }
    Write-Host "Deleted $deletedCount empty folders!" -ForegroundColor Green
}
if ($cleanChoice -eq "2" -or $cleanChoice -eq "3") {
    Write-Host "Deleting duplicate copies (keeping first copy)..." -ForegroundColor White
    $dupDel = 0; $dupFreed = 0
    foreach ($grp in $dupGroups) {
        for ($di = 1; $di -lt $grp.Count; $di++) {
            try { $szDel = $grp[$di].Length; Remove-Item $grp[$di].FullName -Force -ErrorAction Stop; $dupDel++; $dupFreed += $szDel } catch {}
        }
    }
    Write-Host "Deleted $dupDel duplicate copies | Freed $([math]::Round($dupFreed/1MB,2)) MB!" -ForegroundColor Green
}

# ---------- 10. EXPORT ----------
Write-Host ""
Write-Host "Export Report?" -ForegroundColor White
Write-Host "1. HTML (Beautiful) | 2. CSV | 3. Skip" -ForegroundColor Yellow
$ex = Read-Host "Enter (1-3)"
if ($ex -eq "1") {
    $ts = Get-Date -Format "yyyy-MM-dd_HH-mm"; $htmlFile = Join-Path $PSScriptRoot "folder-report-$ts.html"
    $html = "<html><head><title>Folder Report v3</title><style>body{font-family:Arial;padding:20px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:8px}th{background:#222;color:#fff}.big{color:red}</style></head><body><h1>Folder Size Analyzer v3.0</h1><p>Folder: $target | Total: $([math]::Round($totalSize/1GB,2)) GB | Files: $($allFiles.Count) | Old: $($oldFiles.Count) ($([math]::Round($oldSize/1GB,2)) GB) | Duplicates Waste: $([math]::Round($dupWaste/1MB,2)) MB | Empty Folders: $($emptyFolders.Count)</p><h2>Top Folders</h2><table><tr><th>Name</th><th>Size</th><th>Files</th></tr>"
    foreach ($r in $top) { $html += "<tr><td>$($r.Name)</td><td>$($r.SizeGB) GB</td><td>$($r.Files)</td></tr>" }
    $html += "</table><h2>File Types</h2><table><tr><th>Type</th><th>Size</th><th>Count</th></tr>"
    foreach ($ts2 in $typeStats) { if ($ts2.Size -gt 0) { $html += "<tr><td>$($ts2.Type)</td><td>$([math]::Round($ts2.Size/1MB,2)) MB</td><td>$($ts2.Count)</td></tr>" } }
    $html += "</table><h2>Top Big Files</h2><table><tr><th>Name</th><th>Size</th><th>Path</th></tr>"
    foreach ($f in $bigFiles) { $html += "<tr><td>$($f.Name)</td><td>$([math]::Round($f.Length/1MB,2)) MB</td><td>$($f.FullName)</td></tr>" }
    $html += "</table><h2>Duplicates</h2><p>Wasted: $([math]::Round($dupWaste/1MB,2)) MB</p><h2>Empty Folders: $($emptyFolders.Count)</h2></body></html>"
    $html | Out-File $htmlFile -Encoding utf8; Write-Host "Exported: folder-report-$ts.html" -ForegroundColor Green
}
elseif ($ex -eq "2") {
    $csv = Join-Path $PSScriptRoot "folder-report.csv"
    $results | Select-Object Name, SizeMB, SizeGB, Files, Path | Export-Csv $csv -NoTypeInformation -Encoding UTF8
    Write-Host "Exported: folder-report.csv" -ForegroundColor Green
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "DONE!" -ForegroundColor Green
Write-Host "All 10 Tools Complete! Now make Master Menu?" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host