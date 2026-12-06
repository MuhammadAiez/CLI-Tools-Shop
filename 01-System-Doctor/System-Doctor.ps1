# SYSTEM DOCTOR - v7.0 - 20 CHECKS - Community Edition
# For All Windows Users - Free, Open, Community Tool

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "   SYSTEM DOCTOR v7.0 - 20 CHECKS" -ForegroundColor Cyan
Write-Host "   Full Body Checkup For All Windows Users" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

$score = 0
$html = @()
$html += "<html><body style='font-family:Arial; padding:20px;'><h1>System Doctor v7.0 - 20 Checks Report</h1><p>Date: $(Get-Date) | PC: $env:COMPUTERNAME | User: $env:USERNAME</p><hr>"

function Add-Check($num, $name, $status, $points, $isPass) {
    $color = if ($isPass) { "Green" } else { "Red" }
    Write-Host "$num. $name : $status" -ForegroundColor $color
    $script:html += "<p><b>$num. $name :</b> $status</p>"
    if ($isPass) { $script:score += $points }
}

# 1 DISK
$disk = Get-PSDrive C
$freeGB = [math]::Round($disk.Free / 1GB, 2)
Add-Check 1 "DISK C:" "$freeGB GB Free" 5 ($freeGB -gt 10)

# 2 RAM
$os = Get-CimInstance Win32_OperatingSystem
$freeRAM = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$totalRAM = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
Add-Check 2 "RAM" "$freeRAM GB Free / $totalRAM GB Total" 5 ($freeRAM -gt 2)

# 3 CPU
$cpu = Get-CimInstance Win32_Processor
Add-Check 3 "CPU" "$($cpu.Name) - Load: $($cpu.LoadPercentage)%" 5 ($cpu.LoadPercentage -lt 80)

# 4 GPU
$gpu = Get-CimInstance Win32_VideoController
$gpuName = if ($gpu) { $gpu[0].Name } else { "No GPU Found" }
Add-Check 4 "GPU" $gpuName 5 ($gpu -ne $null)

# 5 INTERNET
$netOk = Test-Connection google.com -Count 1 -Quiet
Add-Check 5 "INTERNET" $(if ($netOk) { "Working" } else { "No Internet" }) 5 $netOk

# 6 SPEED
if ($netOk) {
    $s = Get-Date; try { Invoke-WebRequest -Uri "https://www.google.com" -UseBasicParsing -TimeoutSec 5 | Out-Null; $ms = [math]::Round(((Get-Date) - $s).TotalMilliseconds) } catch { $ms = 999 }
    Add-Check 6 "SPEED" "Google Ping: ${ms}ms" 5 ($ms -lt 500)
} else { Add-Check 6 "SPEED" "Skipped - No Internet" 5 $false }

# 7 BATTERY
$batt = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
if ($batt) { Add-Check 7 "BATTERY" "$($batt.EstimatedChargeRemaining)% Remaining" 5 ($batt.EstimatedChargeRemaining -gt 20) }
else { Add-Check 7 "BATTERY" "Desktop PC - No Battery Needed" 5 $true }

# 8 UPTIME
$up = (Get-Date) - $os.LastBootUpTime
Add-Check 8 "UPTIME" "$([math]::Round($up.TotalHours,1)) Hours Since Last Restart" 5 ($up.TotalHours -lt 72)

# 9 DEFENDER
try { $def = Get-MpComputerStatus; Add-Check 9 "DEFENDER" $(if ($def.RealTimeProtectionEnabled) { "ON - Protected" } else { "OFF - At Risk" }) 5 $def.RealTimeProtectionEnabled }
catch { Add-Check 9 "DEFENDER" "Need Admin Rights To Check" 5 $false }

# 10 FIREWALL
try { $fw = Get-NetFirewallProfile -Profile Domain,Public,Private -ErrorAction Stop; $fwOn = ($fw | Where-Object Enabled -eq $true).Count -gt 0; Add-Check 10 "FIREWALL" $(if ($fwOn) { "ON - Protected" } else { "OFF" }) 5 $fwOn }
catch { Add-Check 10 "FIREWALL" "Cannot Check" 5 $false }

# 11 TEMP JUNK
$tempSize = [math]::Round((Get-ChildItem $env:TEMP -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
Add-Check 11 "TEMP JUNK" "$tempSize MB Junk Files Found" 5 ($tempSize -lt 1000)

# 12 STARTUP
$startup = Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue
$stCount = if ($startup) { $startup.Count } else { 0 }
Add-Check 12 "STARTUP APPS" "$stCount Apps Auto-Start On Boot" 5 ($stCount -lt 10)

# 13 WINDOWS
Add-Check 13 "WINDOWS" "$($os.Caption) - Build $($os.BuildNumber)" 5 $true

# 14 DISK HEALTH
try { $pd = Get-PhysicalDisk -ErrorAction Stop | Select-Object -First 1; Add-Check 14 "DISK HEALTH" "$($pd.FriendlyName) - $($pd.HealthStatus) - $($pd.MediaType)" 5 ($pd.HealthStatus -eq "Healthy") }
catch { Add-Check 14 "DISK HEALTH" "Need Admin Rights To Check" 5 $false }

# 15 WIFI
try { $wifi = Get-NetAdapter -Name "*Wi-Fi*" -ErrorAction Stop | Where-Object Status -eq "Up"; $wifiStatus = if ($wifi) { "Connected - $($wifi.LinkSpeed)" } else { "Not Connected / Wired PC" }; Add-Check 15 "WIFI" $wifiStatus 5 $true }
catch { Add-Check 15 "WIFI" "No WiFi Adapter" 5 $true }

# 16 BLUETOOTH
$bt = Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue | Where-Object Status -eq "OK"
Add-Check 16 "BLUETOOTH" $(if ($bt) { "$($bt.Count) Device(s) Found" } else { "No Bluetooth / Turned Off" }) 5 $true

# 17 DISPLAY
try { $disp = Get-CimInstance Win32_VideoController | Select-Object -First 1; Add-Check 17 "DISPLAY" "$($disp.CurrentHorizontalResolution)x$($disp.CurrentVerticalResolution) - $($disp.CurrentRefreshRate)Hz" 5 ($disp.CurrentHorizontalResolution -ge 1280) }
catch { Add-Check 17 "DISPLAY" "Cannot Check" 5 $false }

# 18 AUDIO
$audio = Get-PnpDevice -Class "MEDIA" -ErrorAction SilentlyContinue | Where-Object Status -eq "OK"
Add-Check 18 "AUDIO" $(if ($audio) { "$($audio.Count) Audio Device(s) OK" } else { "No Audio Device Found" }) 5 ($audio -ne $null)

# 19 USB DEVICES
$usb = Get-PnpDevice -Class USB -ErrorAction SilentlyContinue | Where-Object Status -eq "OK"
Add-Check 19 "USB" "$($usb.Count) USB Device(s) Connected" 5 $true

# 20 POWER PLAN
try { $plan = powercfg /getactivescheme; Add-Check 20 "POWER PLAN" $plan.Trim() 5 $true }
catch { Add-Check 20 "POWER PLAN" "Balanced (Default)" 5 $true }

# FINAL SCORE
Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "   HEALTH SCORE: $score / 100" -ForegroundColor Yellow
if ($score -ge 85) { Write-Host "   STATUS: EXCELLENT - PC IS SUPER HEALTHY!" -ForegroundColor Green }
elseif ($score -ge 60) { Write-Host "   STATUS: GOOD - NEEDS LITTLE CLEANUP" -ForegroundColor Yellow }
else { Write-Host "   STATUS: CRITICAL - NEEDS FIX NOW!" -ForegroundColor Red }
Write-Host "=========================================" -ForegroundColor Cyan

$html += "<hr><h2>Health Score: $score / 100</h2></body></html>"
$html | Out-File -FilePath "Health-Report.html" -Encoding utf8
Write-Host "Report Saved: Health-Report.html" -ForegroundColor Cyan

Write-Host ""
$choice = Read-Host "Do You Want To Clean Temp Files ($tempSize MB)? (Y / N)"
if ($choice -eq "Y" -or $choice -eq "y") {
    Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "Done! Temp Files Cleaned Successfully." -ForegroundColor Green
} else {
    Write-Host "Skipped Cleaning. No Problem." -ForegroundColor Gray
}
Write-Host "Thanks For Using System Doctor v7.0 - Please Share It With Community!" -ForegroundColor Cyan