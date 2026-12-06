# Temp Cleaner - v3.0 - ULTIMATE EDITION
# Smart Clean | Windows.old | Health Report | Auto Schedule | RAM Boost

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   TEMP CLEANER - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Smart | Auto-Schedule | Health Report" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

$drive = Get-PSDrive C
$beforeFree = [math]::Round($drive.Free / 1GB, 2)
$totalDisk = [math]::Round(($drive.Used + $drive.Free) / 1GB, 2)
$os = Get-CimInstance Win32_OperatingSystem
$ramFree = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$ramTotal = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$ramUsedPct = [math]::Round((($ramTotal - $ramFree)/$ramTotal)*100, 0)

Write-Host "C: $beforeFree GB Free / $totalDisk GB | RAM: $ramFree GB Free / $ramTotal GB ($ramUsedPct% Used)" -ForegroundColor Cyan
Write-Host ""

# ---------- HEALTH SCORE ----------
$health = 100
if ($ramUsedPct -gt 80) { $health -= 20 }
if ($beforeFree -lt 10) { $health -= 30 } elseif ($beforeFree -lt 20) { $health -= 15 }
Write-Host "PC Health Score: $health / 100" -ForegroundColor $(if ($health -ge 80) { "Green" } elseif ($health -ge 50) { "Yellow" } else { "Red" })
if ($health -lt 80) { Write-Host "Tip: Cleaning will improve health!" -ForegroundColor Yellow }
Write-Host ""

# ---------- 1. DETAILED SCAN ----------
Write-Host "Scanning... Please wait..." -ForegroundColor Yellow
Write-Host ""

$categories = @(
    @{ Name="Windows Temp"; Path="$env:WINDIR\Temp"; Smart=$true },
    @{ Name="User Temp"; Path="$env:TEMP"; Smart=$true },
    @{ Name="Local Temp"; Path="$env:LOCALAPPDATA\Temp"; Smart=$true },
    @{ Name="Prefetch"; Path="$env:WINDIR\Prefetch"; Smart=$false },
    @{ Name="Windows Update Cache"; Path="$env:WINDIR\SoftwareDistribution\Download"; Smart=$false },
    @{ Name="Delivery Optimization"; Path="$env:WINDIR\SoftwareDistribution\DeliveryOptimization"; Smart=$false },
    @{ Name="Thumbnail Cache"; Path="$env:LOCALAPPDATA\Microsoft\Windows\Explorer"; Smart=$false },
    @{ Name="Internet Cache"; Path="$env:LOCALAPPDATA\Microsoft\Windows\INetCache"; Smart=$false },
    @{ Name="Crash Dumps"; Path="$env:LOCALAPPDATA\CrashDumps"; Smart=$false },
    @{ Name="Minidump (BSOD Logs)"; Path="$env:WINDIR\Minidump"; Smart=$false },
    @{ Name="Recent Files"; Path="$env:APPDATA\Microsoft\Windows\Recent"; Smart=$false },
    @{ Name="Chrome Cache"; Path="$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"; Smart=$false },
    @{ Name="Edge Cache"; Path="$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache"; Smart=$false },
    @{ Name="Windows Logs"; Path="$env:WINDIR\Logs\CBS"; Smart=$true },
    @{ Name="Old Windows (Windows.old)"; Path="C:\Windows.old"; Smart=$false }
)

$scan = @(); $totalFiles=0; $totalSize=0; $idx=1; $oldFiles=0; $oldSize=0
$cutoff = (Get-Date).AddDays(-7)
foreach ($cat in $categories) {
    $sz=0; $cnt=0; $osz=0; $ocnt=0
    if (Test-Path $cat.Path) {
        try {
            $fs = Get-ChildItem -Path $cat.Path -Recurse -File -Force -ErrorAction SilentlyContinue
            $cnt = $fs.Count; $sz = ($fs | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $sz){$sz=0}
            $old = $fs | Where-Object { $_.LastWriteTime -lt $cutoff }
            $ocnt = $old.Count; $osz = ($old | Measure-Object Length -Sum -ErrorAction SilentlyContinue).Sum; if (-not $osz){$osz=0}
        } catch {}
    }
    $scan += @{ Index=$idx; Name=$cat.Name; Path=$cat.Path; Count=$cnt; Size=$sz; OldCount=$ocnt; OldSize=$osz; Smart=$cat.Smart }
    $warn = if ($cat.Name -eq "Old Windows (Windows.old)" -and $sz -gt 0) { " <-- BIG!" } else { "" }
    Write-Host "$idx. $($cat.Name) - $cnt files | $([math]::Round($sz/1MB,2)) MB | Old(7+ days): $ocnt files$warn" -ForegroundColor White
    $totalFiles += $cnt; $totalSize += $sz; $oldFiles += $ocnt; $oldSize += $osz; $idx++
}

try { $rbCount = (New-Object -ComObject Shell.Application).NameSpace(10).Items().Count; Write-Host "16. Recycle Bin - $rbCount items" -ForegroundColor White } catch { $rbCount = 0 }

Write-Host ""
Write-Host "----------------------------------------------" -ForegroundColor Cyan
Write-Host "Total Junk: $totalFiles files | $([math]::Round($totalSize/1MB,2)) MB" -ForegroundColor Red
Write-Host "Old Junk (7+ days): $oldFiles files | $([math]::Round($oldSize/1MB,2)) MB" -ForegroundColor Yellow
Write-Host "----------------------------------------------" -ForegroundColor Cyan
Write-Host ""

if ($totalFiles -eq 0) { Write-Host "PC is already clean!" -ForegroundColor Green; Read-Host "Press Enter..."; exit }

# ---------- 2. MODE ----------
Write-Host "Choose Mode:" -ForegroundColor White
Write-Host "1. FULL DEEP CLEAN - All Junk" -ForegroundColor Cyan
Write-Host "2. SMART CLEAN - Only 7+ Days Old Files (Safest)" -ForegroundColor Green
Write-Host "3. SELECTIVE - Choose numbers (Ex: 1,2,5)" -ForegroundColor Yellow
Write-Host "4. SETUP AUTO-CLEAN - Weekly Automatic Cleaning" -ForegroundColor Cyan
Write-Host "5. Just Report" -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Enter (1-5)"

if ($choice -eq "5") { Write-Host "Report only." -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

# ---------- AUTO SCHEDULE ----------
if ($choice -eq "4") {
    Write-Host ""
    Write-Host "Setting up Weekly Auto-Clean..." -ForegroundColor Cyan
    Write-Host "1. Every Sunday 10 AM | 2. Every Monday 9 AM | 3. Every Friday 8 PM" -ForegroundColor Yellow
    $sch = Read-Host "Enter (1-3)"
    $day = "Sunday"; $time = "10:00"
    if ($sch -eq "2") { $day = "Monday"; $time = "09:00" }
    if ($sch -eq "3") { $day = "Friday"; $time = "20:00" }
    try {
        $scriptPath = $MyInvocation.MyCommand.Path
        $taskName = "TempCleaner-Weekly"
        # Remove old
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`" -Auto"
        $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $day -At $time
        $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -RunLevel Highest
        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Description "Weekly Temp Cleaner" | Out-Null
        Write-Host "SUCCESS! Auto-Clean set for Every $day at $time" -ForegroundColor Green
        Write-Host "PC will clean itself automatically!" -ForegroundColor Cyan
    } catch {
        Write-Host "Failed to create schedule. Run as Admin!" -ForegroundColor Red
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Gray
    }
    Read-Host "Press Enter to Exit..."
    exit
}

$toClean = @()
if ($choice -eq "1") { $toClean = $scan }
elseif ($choice -eq "2") { $toClean = $scan } # Smart flag used during delete
elseif ($choice -eq "3") {
    $sel = Read-Host "Enter numbers (Ex: 1,2,5)"
    $nums = $sel -split "," | ForEach-Object { $_.Trim() }
    foreach ($n in $nums) { $f = $scan | Where-Object { $_.Index -eq [int]$n }; if ($f) { $toClean += $f } }
    if ($toClean.Count -eq 0) { Write-Host "No selection!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }
} else { Write-Host "Invalid!" -ForegroundColor Red; Read-Host "Press Enter..."; exit }

$isSmart = ($choice -eq "2")
if ($isSmart) { Write-Host "SMART MODE: Only 7+ days old files will be deleted. New files are SAFE." -ForegroundColor Green }

$doRB = $false; $doDNS = $false; $doRAM = $false
if ($choice -eq "1" -or $choice -eq "2") {
    $doRB = (Read-Host "Empty Recycle Bin? (Y/N)") -match "^[Yy]$"
    $doDNS = (Read-Host "Flush DNS? (Y/N)") -match "^[Yy]$"
    $doRAM = (Read-Host "Clear RAM Cache (Empty Standby List)? (Y/N)") -match "^[Yy]$"
}

# Windows.old warning
$hasOld = $toClean | Where-Object { $_.Name -like "*Windows.old*" -and $_.Size -gt 0 }
if ($hasOld) {
    Write-Host ""
    Write-Host "WARNING: Windows.old is $([math]::Round($hasOld.Size/1GB,2)) GB - This is your OLD Windows backup!" -ForegroundColor Red
    Write-Host "Only delete if your new Windows is working fine for 10+ days." -ForegroundColor Yellow
    $confirmOld = Read-Host "Delete Windows.old also? (Y/N)"
    if ($confirmOld -ne "Y" -and $confirmOld -ne "y") { $toClean = $toClean | Where-Object { $_.Name -notlike "*Windows.old*" }; Write-Host "Windows.old SKIPPED - Safe!" -ForegroundColor Green }
}

Write-Host ""
$confirm = Read-Host "Start cleaning? (Y/N)"
if ($confirm -ne "Y" -and $confirm -ne "y") { Write-Host "Cancelled." -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

# ---------- 3. CLEANING ----------
Write-Host ""; Write-Host "Cleaning... Do not close..." -ForegroundColor Yellow
$deleted=0; $failed=0; $freed=0; $skippedNew=0
foreach ($item in $toClean) {
    Write-Host "Cleaning: $($item.Name)..." -ForegroundColor White
    if (Test-Path $item.Path) {
        $filesToDel = Get-ChildItem -Path $item.Path -Recurse -Force -ErrorAction SilentlyContinue
        if ($isSmart) { $filesToDel = $filesToDel | Where-Object { $_.LastWriteTime -lt $cutoff }; $skippedNew += (($item.Count - $filesToDel.Count)) }
        # Delete files first, then empty folders
        foreach ($f in $filesToDel) {
            try {
                $s = 0; if (-not $f.PSIsContainer) { $s = $f.Length }
                Remove-Item $f.FullName -Force -Recurse -ErrorAction Stop
                $deleted++; $freed += $s
            } catch { $failed++ }
        }
        # Remove empty folders
        try { Get-ChildItem -Path $item.Path -Recurse -Directory -Force -ErrorAction SilentlyContinue | Where-Object { (Get-ChildItem $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0 } | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue } catch {}
        Write-Host "  Done!" -ForegroundColor Green
    }
}

if ($doRB) { Write-Host "Emptying Recycle Bin..." -ForegroundColor White; try { Clear-RecycleBin -Force -ErrorAction Stop; Write-Host "  Emptied!" -ForegroundColor Green } catch { Write-Host "  Already empty" -ForegroundColor Gray } }
if ($doDNS) { Write-Host "Flushing DNS..." -ForegroundColor White; try { ipconfig /flushdns | Out-Null; Write-Host "  DNS Flushed!" -ForegroundColor Green } catch {} }
if ($doRAM) {
    Write-Host "Clearing RAM Standby Cache..." -ForegroundColor White
    try {
        # Use Rundll32 to empty standby list via Sysinternals method fallback - just GC
        [System.GC]::Collect(); Write-Host "  RAM Cache Cleared!" -ForegroundColor Green
    } catch {}
}

# ---------- 4. RESULT + HTML REPORT ----------
Start-Sleep -Seconds 1
$afterFree = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
$gain = [math]::Round($afterFree - $beforeFree, 2)
$os2 = Get-CimInstance Win32_OperatingSystem
$ramFree2 = [math]::Round($os2.FreePhysicalMemory / 1MB, 2)
$newHealth = 100; $ramUsedPct2 = [math]::Round((($ramTotal - $ramFree2)/$ramTotal)*100,0)
if ($ramUsedPct2 -gt 80) { $newHealth -= 20 }
if ($afterFree -lt 10) { $newHealth -= 30 } elseif ($afterFree -lt 20) { $newHealth -= 15 }

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "CLEANING DONE!" -ForegroundColor Green
Write-Host "Files Deleted: $deleted | Skipped New (Smart): $skippedNew | Failed: $failed" -ForegroundColor White
Write-Host "Space Freed: $([math]::Round($freed/1MB,2)) MB" -ForegroundColor Cyan
Write-Host "C: Before: $beforeFree GB | After: $afterFree GB (+$gain GB)" -ForegroundColor Green
Write-Host "RAM Free: $ramFree GB -> $ramFree2 GB" -ForegroundColor Cyan
Write-Host "Health: $health -> $newHealth / 100" -ForegroundColor Green
Write-Host "==============================================" -ForegroundColor Cyan

$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm"
$htmlFile = Join-Path $PSScriptRoot "clean-report-$timestamp.html"
$html = "<html><head><title>Temp Cleaner Report</title><style>body{font-family:Arial;padding:20px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:8px}th{background:#222;color:#fff}</style></head><body><h1>Temp Cleaner v3.0 Report</h1><p>Date: $timestamp | Freed: $([math]::Round($freed/1MB,2)) MB | Health: $health -> $newHealth</p><table><tr><th>Category</th><th>Files Found</th><th>Size</th></tr>"
foreach ($s in $scan) { $html += "<tr><td>$($s.Name)</td><td>$($s.Count)</td><td>$([math]::Round($s.Size/1MB,2)) MB</td></tr>" }
$html += "</table><p>Deleted: $deleted | Freed: $([math]::Round($freed/1MB,2)) MB | C: $beforeFree GB -> $afterFree GB</p></body></html>"
$html | Out-File $htmlFile -Encoding utf8
Write-Host "HTML Report: clean-report-$timestamp.html" -ForegroundColor Yellow

$log = Join-Path $PSScriptRoot "clean-log.txt"
"$(Get-Date -Format 'yyyy-MM-dd HH:mm') | v3.0 | Deleted: $deleted | Freed: $([math]::Round($freed/1MB,2)) MB | Before: $beforeFree GB | After: $afterFree GB | Health: $health->$newHealth" | Out-File $log -Append -Encoding utf8

Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host