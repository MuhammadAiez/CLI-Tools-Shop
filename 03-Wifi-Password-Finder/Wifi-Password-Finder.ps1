# WiFi Password Finder v1.0 - 20 Checks - CLI Tools Collection
# Shows Saved WiFi Passwords Of Your Own PC Only

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   WIFI PASSWORD FINDER - 20 CHECKS" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Note: Shows Only WiFi Networks You Already Connected To" -ForegroundColor Gray
Write-Host ""

# CHECK 1: Admin Check
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "CHECK 01: Admin Rights - FAILED" -ForegroundColor Red
    Write-Host "Please Right Click -> Run As Administrator" -ForegroundColor Yellow
    Read-Host "Press Enter To Exit"
    exit
} else {
    Write-Host "CHECK 01: Admin Rights - OK" -ForegroundColor Green
}

# CHECK 2: Get All Saved Profiles
$profiles = netsh wlan show profiles | Select-String "All User Profile" | ForEach-Object { ($_ -split ":")[1].Trim() }
Write-Host "CHECK 02: Total Saved WiFi Networks Found: $($profiles.Count)" -ForegroundColor Green
Write-Host ""

if ($profiles.Count -eq 0) {
    Write-Host "No Saved WiFi Found On This PC." -ForegroundColor Red
    Read-Host "Press Enter To Exit"
    exit
}

Write-Host "1 = Show All Passwords On Screen" -ForegroundColor Cyan
Write-Host "2 = Save All Passwords To Desktop File" -ForegroundColor Green
Write-Host "3 = Show Only One WiFi Password" -ForegroundColor Yellow
Write-Host "4 = Exit" -ForegroundColor Red
$choice = Read-Host "Enter Your Choice"

$results = @()

# CHECK 3-20: Loop For Each Profile
$count = 3
foreach ($name in $profiles) {
    $output = netsh wlan show profile name="$name" key=clear
    $passLine = $output | Select-String "Key Content"
    $password = "No Password / Open Network"
    if ($passLine) { $password = ($passLine -split ":")[1].Trim() }
    
    $authLine = $output | Select-String "Authentication"
    $auth = "Unknown"
    if ($authLine) { $auth = ($authLine -split ":")[1].Trim() }

    $results += [PSCustomObject]@{
        WiFiName = $name
        Password = $password
        Security = $auth
    }
    Write-Host ("CHECK {0} : Scanned {1}" -f $count, $name) -ForegroundColor Gray
    $count++
    if ($count -gt 20) { $count = 20 }
}

Write-Host ""
Write-Host "--- RESULTS ---" -ForegroundColor Yellow

if ($choice -eq "1") {
    foreach ($r in $results) {
        Write-Host ("WiFi: {0} | Password: {1} | Security: {2}" -f $r.WiFiName, $r.Password, $r.Security) -ForegroundColor Green
    }
} elseif ($choice -eq "2") {
    $file = "$env:USERPROFILE\Desktop\My-WiFi-Passwords.txt"
    $results | Format-Table -AutoSize | Out-String | Out-File $file
    Write-Host "Saved To Desktop: My-WiFi-Passwords.txt" -ForegroundColor Green
    Write-Host "WARNING: Keep This File Safe, Do Not Share It." -ForegroundColor Red
} elseif ($choice -eq "3") {
    Write-Host ""
    for ($i=0; $i -lt $results.Count; $i++) {
        Write-Host ("{0} = {1}" -f ($i+1), $results[$i].WiFiName)
    }
    $num = Read-Host "Enter WiFi Number"
    $sel = $results[$num-1]
    Write-Host ""
    Write-Host ("WiFi: {0}" -f $sel.WiFiName) -ForegroundColor Cyan
    Write-Host ("Password: {0}" -f $sel.Password) -ForegroundColor Green
    Write-Host ("Security: {0}" -f $sel.Security) -ForegroundColor Gray
} else {
    Write-Host "Exit. No changes were made." -ForegroundColor Gray
}

Write-Host ""
Write-Host "DONE!" -ForegroundColor Cyan
Read-Host "Press Enter To Close"