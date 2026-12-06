# Startup Apps Manager - v3.0 - ULTIMATE EDITION
# Auto-Optimizer | Services | Delay Manager | Boot History

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   STARTUP APPS MANAGER - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Auto-Optimize | Services | Boot History" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

$backupFolder = Join-Path $PSScriptRoot "Startup-Backup"
if (-not (Test-Path $backupFolder)) { New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null }
$backupFile = Join-Path $backupFolder "backup.json"
$historyFile = Join-Path $PSScriptRoot "boot-history.txt"

# ---------- BOOT INFO + HISTORY ----------
try {
    $os = Get-CimInstance Win32_OperatingSystem
    $lastBoot = $os.LastBootUpTime
    $uptime = (Get-Date) - $lastBoot
    Write-Host "Last Boot: $($lastBoot.ToString('dd MMM yyyy, hh:mm tt')) | On: $([math]::Round($uptime.TotalHours,1)) hrs" -ForegroundColor Cyan
    # Save to history
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm') | Boot: $($lastBoot.ToString('yyyy-MM-dd HH:mm')) | Uptime: $([math]::Round($uptime.TotalHours,1)) hrs" | Out-File $historyFile -Append -Encoding utf8
    # Show last 3 boots
    $hist = Get-Content $historyFile -ErrorAction SilentlyContinue | Select-Object -Last 3
    if ($hist.Count -gt 1) { Write-Host "Recent Boots:" -ForegroundColor Gray; foreach ($h in $hist) { Write-Host "  $h" -ForegroundColor DarkGray } }
} catch {}
Write-Host ""

function Get-Impact($name,$cmd) {
    $high = @("adobe","spotify","discord","telegram","whatsapp","zoom","teams","skype","steam","epic","origin","onedrive","dropbox","google drive","utorrent","bittorrent","ccleaner","avg","avast","mcafee","norton","tiktok","instagram")
    $safe = @("windows defender","security","realtek","intel","amd","nvidia","microsoft","audio","graphics")
    $n = ($name + " " + $cmd).ToLower()
    foreach ($h in $high) { if ($n -match [regex]::Escape($h)) { return "HIGH","Red","Slows boot a lot" } }
    foreach ($s in $safe) { if ($n -match [regex]::Escape($s)) { return "SAFE","Green","KEEP - System / Security" } }
    return "MEDIUM","Yellow","Your choice"
}

# ---------- GET APPS ----------
Write-Host "Scanning apps + services..." -ForegroundColor Yellow
$apps = @()
foreach ($rp in @("HKCU:\Software\Microsoft\Windows\CurrentVersion\Run","HKLM:\Software\Microsoft\Windows\CurrentVersion\Run")) {
    if (Test-Path $rp) {
        try {
            $props = Get-ItemProperty $rp -ErrorAction SilentlyContinue
            foreach ($p in $props.PSObject.Properties) {
                if ($p.Name -notin "PSPath","PSParentPath","PSChildName","PSDrive","PSProvider") {
                    $enabled = $true
                    $approved = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"
                    if (Test-Path $approved) { try { $av = Get-ItemProperty $approved -Name $p.Name -ErrorAction SilentlyContinue; if ($av) { $b = $av.($p.Name); if ($b -is [byte[]] -and $b[0] -eq 3) { $enabled = $false } } } catch {} }
                    $imp = Get-Impact $p.Name $p.Value
                    $apps += [PSCustomObject]@{ Name=$p.Name; Command=$p.Value; Location=$rp; Enabled=$enabled; Source="Registry"; Impact=$imp[0]; Color=$imp[1]; Tip=$imp[2] }
                }
            }
        } catch {}
    }
}
foreach ($sf in @("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup","C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp")) {
    if (Test-Path $sf) { Get-ChildItem $sf -File -ErrorAction SilentlyContinue | ForEach-Object { $imp = Get-Impact $_.BaseName $_.FullName; $apps += [PSCustomObject]@{ Name=$_.BaseName; Command=$_.FullName; Location=$sf; Enabled=$true; Source="Startup Folder"; Impact=$imp[0]; Color=$imp[1]; Tip=$imp[2] } } }
}
try {
    $tasks = Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.Triggers -match "Logon" -or $_.Triggers -match "Boot" }
    foreach ($t in $tasks) { if ($t.TaskName -notlike "*Microsoft*" -and $t.TaskName -notlike "*Windows*" -and $t.TaskName -notlike "DelayedStart-*") { $imp = Get-Impact $t.TaskName $t.Actions.Execute; $apps += [PSCustomObject]@{ Name=$t.TaskName; Command=$t.Actions.Execute; Location=$t.TaskPath; Enabled=($t.State -eq "Ready"); Source="Task Scheduler"; Impact=$imp[0]; Color=$imp[1]; Tip=$imp[2] } } }
} catch {}

# Delayed Tasks
$delayedTasks = @()
try { $delayedTasks = Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -like "DelayedStart-*" } } catch {}

# Services (Auto-start, non-Microsoft)
$services = @()
try {
    $services = Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.StartType -eq "Automatic" -and $_.Status -eq "Running" -and $_.DisplayName -notmatch "Windows|Microsoft|Security|Defender" } | Select-Object -First 20
} catch {}

$apps = $apps | Sort-Object { if ($_.Impact -eq "HIGH") { 0 } elseif ($_.Impact -eq "MEDIUM") { 1 } else { 2 } }, Name

Write-Host ""
Write-Host "----- STARTUP APPS ($($apps.Count)) -----" -ForegroundColor White
$i=1; foreach ($a in $apps) { $st = if ($a.Enabled) { "ENABLED" } else { "DISABLED" }; Write-Host "$i. $($a.Name) - [$st] - $($a.Impact) - $($a.Source)" -ForegroundColor $a.Color; Write-Host "   $($a.Tip)" -ForegroundColor Gray; $i++ }
if ($delayedTasks.Count -gt 0) { Write-Host ""; Write-Host "Delayed Apps ($($delayedTasks.Count)):" -ForegroundColor Cyan; foreach ($d in $delayedTasks) { Write-Host "  - $($d.TaskName) [$($d.State)]" -ForegroundColor Gray } }
if ($services.Count -gt 0) { Write-Host ""; Write-Host "Auto Services Running ($($services.Count) shown):" -ForegroundColor Cyan; foreach ($s in $services) { Write-Host "  - $($s.DisplayName) [$($s.Name)]" -ForegroundColor Gray } }
Write-Host ""

$enabledApps = $apps | Where-Object { $_.Enabled }
$highCount = ($enabledApps | Where-Object { $_.Impact -eq "HIGH" }).Count
$bootScore = 100 - ($enabledApps.Count * 5) - ($highCount * 10); if ($bootScore -lt 0) { $bootScore = 0 }
Write-Host "Boot Score: $bootScore / 100 | Enabled: $($enabledApps.Count) | HIGH: $highCount | Delayed: $($delayedTasks.Count)" -ForegroundColor $(if ($bootScore -ge 80) { "Green" } elseif ($bootScore -ge 50) { "Yellow" } else { "Red" })
Write-Host ""

# ---------- MENU ----------
Write-Host "What to do?" -ForegroundColor White
Write-Host "1. AUTO-OPTIMIZE - 1 Click, PC khud fast karega (Best)" -ForegroundColor Cyan
Write-Host "2. Disable One / Multiple" -ForegroundColor Yellow
Write-Host "3. Disable ALL HIGH Impact" -ForegroundColor Yellow
Write-Host "4. Delay App (30 sec baad khule)" -ForegroundColor Yellow
Write-Host "5. Manage Delayed Apps (View / Remove Delay)" -ForegroundColor Yellow
Write-Host "6. Manage Services (Stop Heavy Service)" -ForegroundColor Yellow
Write-Host "7. Enable App" -ForegroundColor Yellow
Write-Host "8. Backup / Restore" -ForegroundColor Yellow
Write-Host "9. Export HTML Report" -ForegroundColor Yellow
Write-Host "10. Just Report" -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Enter (1-10)"
if ($choice -eq "10") { Write-Host "Report only." -ForegroundColor Yellow; Read-Host "Press Enter..."; exit }

function Backup-One($app) {
    $data = @{ Name=$app.Name; Command=$app.Command; Location=$app.Location; Source=$app.Source; Date=(Get-Date -Format 'yyyy-MM-dd HH:mm') }
    $ex = @(); if (Test-Path $backupFile) { try { $ex = Get-Content $backupFile -Raw | ConvertFrom-Json; if ($ex -isnot [array]) { $ex = @($ex) } } catch {} }
    $ex = $ex | Where-Object { $_.Name -ne $app.Name }; $ex += $data; $ex | ConvertTo-Json -Depth 3 | Out-File $backupFile -Encoding utf8
}
function Disable-App($app) {
    Backup-One $app
    if ($app.Source -eq "Registry") {
        try { $ap = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; if (-not (Test-Path $ap)) { New-Item -Path $ap -Force | Out-Null }; Set-ItemProperty -Path $ap -Name $app.Name -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -Force -ErrorAction SilentlyContinue; Write-Host "Disabled: $($app.Name)" -ForegroundColor Green; return $true } catch { Write-Host "Failed: $($app.Name)" -ForegroundColor Red; return $false }
    }
    elseif ($app.Source -eq "Startup Folder") { try { Move-Item $app.Command (Join-Path $backupFolder "$($app.Name)$([System.IO.Path]::GetExtension($app.Command))") -Force -ErrorAction Stop; Write-Host "Disabled: $($app.Name)" -ForegroundColor Green; return $true } catch { Write-Host "Failed: $($app.Name)" -ForegroundColor Red; return $false } }
    elseif ($app.Source -eq "Task Scheduler") { try { Disable-ScheduledTask -TaskName $app.Name -ErrorAction Stop | Out-Null; Write-Host "Disabled: $($app.Name)" -ForegroundColor Green; return $true } catch { Write-Host "Failed: $($app.Name) - Need Admin" -ForegroundColor Red; return $false } }
    return $false
}
function Enable-App($app) {
    if ($app.Source -eq "Registry") { try { $ap = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; Set-ItemProperty -Path $ap -Name $app.Name -Value ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) -Force -ErrorAction SilentlyContinue; Write-Host "Enabled: $($app.Name)" -ForegroundColor Green } catch { Write-Host "Failed" -ForegroundColor Red } }
    elseif ($app.Source -eq "Task Scheduler") { try { Enable-ScheduledTask -TaskName $app.Name | Out-Null; Write-Host "Enabled: $($app.Name)" -ForegroundColor Green } catch { Write-Host "Failed" -ForegroundColor Red } }
    else { Write-Host "Restore from Startup-Backup folder" -ForegroundColor Yellow }
}

$done=0
if ($choice -eq "1") {
    Write-Host ""; Write-Host "AUTO-OPTIMIZER Running..." -ForegroundColor Cyan
    Write-Host "Rule: HIGH -> Disable | MEDIUM -> Delay 30 sec | SAFE -> Keep" -ForegroundColor White
    $confirm = Read-Host "Continue? (Y/N)"
    if ($confirm -match "^[Yy]$") {
        foreach ($a in $apps) {
            if (-not $a.Enabled) { continue }
            if ($a.Impact -eq "HIGH") { if (Disable-App $a) { $done++ } }
            elseif ($a.Impact -eq "MEDIUM") {
                # Delay MEDIUM
                try {
                    $tn = "DelayedStart-$($a.Name -replace '[^a-zA-Z0-9]','')"
                    Unregister-ScheduledTask -TaskName $tn -Confirm:$false -ErrorAction SilentlyContinue
                    $act = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-Command `"Start-Sleep -Seconds 30; Start-Process '$($a.Command)'`""
                    $trg = New-ScheduledTaskTrigger -AtLogOn; $trg.Delay = "PT30S"
                    Register-ScheduledTask -TaskName $tn -Action $act -Trigger $trg -Description "Delayed Start for $($a.Name)" | Out-Null
                    if (Disable-App $a) { Write-Host "Delayed 30s: $($a.Name)" -ForegroundColor Cyan; $done++ }
                } catch {}
            }
        }
        Write-Host ""; Write-Host "AUTO-OPTIMIZE DONE! Changed: $done" -ForegroundColor Green
        Write-Host "New Boot Score Estimate: $([math]::Min(100, $bootScore + ($done * 8))) / 100" -ForegroundColor Green
    }
}
elseif ($choice -eq "2") {
    $sel = Read-Host "Enter numbers (Ex: 1,3,5)"
    foreach ($n in ($sel -split "," | ForEach-Object { $_.Trim() })) { if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $apps.Count) { if (Disable-App $apps[[int]$n-1]) { $done++ } } }
}
elseif ($choice -eq "3") { $c = Read-Host "Disable ALL HIGH? (Y/N)"; if ($c -match "^[Yy]$") { foreach ($a in $apps) { if ($a.Impact -eq "HIGH" -and $a.Enabled) { if (Disable-App $a) { $done++ } } } } }
elseif ($choice -eq "4") {
    $n = Read-Host "Enter app number to DELAY"; $dsec = Read-Host "Delay seconds? [30]"; if ($dsec -notmatch "^\d+$") { $dsec = 30 } else { $dsec = [int]$dsec }
    if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $apps.Count) {
        $app = $apps[[int]$n-1]
        try { $tn = "DelayedStart-$($app.Name -replace '[^a-zA-Z0-9]','')"; Unregister-ScheduledTask -TaskName $tn -Confirm:$false -ErrorAction SilentlyContinue; $act = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-Command `"Start-Sleep -Seconds $dsec; Start-Process '$($app.Command)'`""; $trg = New-ScheduledTaskTrigger -AtLogOn; $trg.Delay = "PT${dsec}S"; Register-ScheduledTask -TaskName $tn -Action $act -Trigger $trg -Description "Delayed Start" | Out-Null; if (Disable-App $app) { $done++; Write-Host "Delayed: $($app.Name) after $dsec sec" -ForegroundColor Cyan } } catch { Write-Host "Failed: $($_.Exception.Message)" -ForegroundColor Red }
    }
}
elseif ($choice -eq "5") {
    if ($delayedTasks.Count -eq 0) { Write-Host "No delayed apps!" -ForegroundColor Yellow }
    else {
        $j=1; foreach ($d in $delayedTasks) { Write-Host "$j. $($d.TaskName) [$($d.State)]" -ForegroundColor White; $j++ }
        $rm = Read-Host "Enter number to REMOVE delay (App will not auto-start) OR 'A' for All"
        if ($rm -eq "A" -or $rm -eq "a") { foreach ($d in $delayedTasks) { Unregister-ScheduledTask -TaskName $d.TaskName -Confirm:$false; Write-Host "Removed: $($d.TaskName)" -ForegroundColor Green; $done++ } }
        elseif ($rm -match "^\d+$" -and [int]$rm -ge 1 -and [int]$rm -le $delayedTasks.Count) { Unregister-ScheduledTask -TaskName $delayedTasks[[int]$rm-1].TaskName -Confirm:$false; Write-Host "Removed delay!" -ForegroundColor Green; $done++ }
    }
}
elseif ($choice -eq "6") {
    if ($services.Count -eq 0) { Write-Host "No heavy services found!" -ForegroundColor Green }
    else {
        $j=1; foreach ($s in $services) { Write-Host "$j. $($s.DisplayName) [$($s.Name)]" -ForegroundColor White; $j++ }
        $sn = Read-Host "Enter service number to STOP (Temporary, till restart)"
        if ($sn -match "^\d+$" -and [int]$sn -ge 1 -and [int]$sn -le $services.Count) { try { Stop-Service -Name $services[[int]$sn-1].Name -Force -ErrorAction Stop; Write-Host "Stopped: $($services[[int]$sn-1].DisplayName)" -ForegroundColor Green; $done++ } catch { Write-Host "Failed - Need Admin!" -ForegroundColor Red } }
    }
}
elseif ($choice -eq "7") { $n = Read-Host "Enter number to ENABLE"; if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $apps.Count) { Enable-App $apps[[int]$n-1]; $done++ } }
elseif ($choice -eq "8") {
    Write-Host "1. Backup Now | 2. Restore From Backup" -ForegroundColor Yellow
    $br = Read-Host "Enter (1-2)"
    if ($br -eq "1") { foreach ($a in $apps) { Backup-One $a }; Write-Host "Backup Saved: $($apps.Count) apps" -ForegroundColor Green; $done = $apps.Count }
    else { if (-not (Test-Path $backupFile)) { Write-Host "No backup!" -ForegroundColor Yellow } else { $bk = Get-Content $backupFile -Raw | ConvertFrom-Json; foreach ($b in $bk) { Enable-App ([PSCustomObject]@{ Name=$b.Name; Command=$b.Command; Location=$b.Location; Source=$b.Source }); $done++ }; Write-Host "Restored $done apps!" -ForegroundColor Green } }
}
elseif ($choice -eq "9") {
    $ts = Get-Date -Format "yyyy-MM-dd_HH-mm"; $htmlFile = Join-Path $PSScriptRoot "startup-report-$ts.html"
    $html = "<html><head><title>Startup Report</title><style>body{font-family:Arial;padding:20px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:8px}th{background:#222;color:#fff}</style></head><body><h1>Startup Apps Manager v3.0 Report</h1><p>Boot Score: $bootScore / 100 | Total: $($apps.Count) | Enabled: $($enabledApps.Count)</p><table><tr><th>Name</th><th>Enabled</th><th>Impact</th><th>Source</th></tr>"
    foreach ($a in $apps) { $html += "<tr><td>$($a.Name)</td><td>$($a.Enabled)</td><td>$($a.Impact)</td><td>$($a.Source)</td></tr>" }
    $html += "</table><p>Delayed: $($delayedTasks.Count) | Services: $($services.Count)</p></body></html>"
    $html | Out-File $htmlFile -Encoding utf8; Write-Host "HTML Report: startup-report-$ts.html" -ForegroundColor Green; $done = $apps.Count
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "DONE! Changed: $done" -ForegroundColor Green
Write-Host "Restart PC to see faster boot!" -ForegroundColor Yellow
Write-Host "Backup: Startup-Backup/backup.json" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host