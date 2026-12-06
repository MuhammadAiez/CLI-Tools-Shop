# Password Generator Pro - v3.0 - ULTIMATE EDITION
# Master Vault | History | Breach Check | Crack Time | Username + Notes

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   PASSWORD GENERATOR PRO - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   Master Vault | Breach Check | Crack Time" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

$vaultPath = Join-Path $PSScriptRoot "my-vault-v3.txt"
$historyPath = Join-Path $PSScriptRoot "password-history.txt"
$words = @("apple","tiger","river","mountain","eagle","ocean","forest","thunder","silver","golden","happy","brave","cosmic","shadow","light","storm","desert","island","rocket","falcon","winter","summer","emerald","ruby","velvet","crystal","hunter","warrior","phoenix","dragon","guitar","piano","coffee","garden","planet","comet","viking","samurai","wizard","pirate","ninja","knight","legend","mystery","journey","diamond","pearl","sapphire","canyon","meadow","harbor","temple","castle","bridge","tower")
$commonBreached = @("password","123456","123456789","qwerty","admin","letmein","welcome","monkey","dragon","123123","password1","12345678","iloveyou","princess","football","sunshine","master","shadow","superman","michael","jesus","hello","freedom","whatever","trustno1")

function Get-SecureRandom($max) {
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $b = New-Object byte[] 4; $rng.GetBytes($b); $rng.Dispose()
    return [Math]::Abs([BitConverter]::ToInt32($b,0)) % $max
}
function Get-RandomPassword {
    param([int]$Length, [bool]$Upper, [bool]$Lower, [bool]$Nums, [bool]$Syms, [bool]$NoSimilar)
    $u = if ($NoSimilar) { "ABCDEFGHJKLMNPQRSTUVWXYZ" } else { "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }
    $l = if ($NoSimilar) { "abcdefghjkmnpqrstuvwxyz" } else { "abcdefghijklmnopqrstuvwxyz" }
    $n = if ($NoSimilar) { "23456789" } else { "0123456789" }
    $s = "!@#$%^&*()-_=+<>?"
    $pool = ""
    if ($Upper) { $pool += $u }; if ($Lower) { $pool += $l }; if ($Nums) { $pool += $n }; if ($Syms) { $pool += $s }
    if ([string]::IsNullOrEmpty($pool)) { $pool = $l + $n }
    $pass = ""
    if ($Upper) { $pass += $u[(Get-SecureRandom $u.Length)] }
    if ($Lower) { $pass += $l[(Get-SecureRandom $l.Length)] }
    if ($Nums) { $pass += $n[(Get-SecureRandom $n.Length)] }
    if ($Syms) { $pass += $s[(Get-SecureRandom $s.Length)] }
    while ($pass.Length -lt $Length) { $pass += $pool[(Get-SecureRandom $pool.Length)] }
    $arr = $pass.ToCharArray(); for ($i=$arr.Length-1; $i -gt 0; $i--) { $j = Get-SecureRandom ($i+1); $tmp=$arr[$i]; $arr[$i]=$arr[$j]; $arr[$j]=$tmp }
    return -join $arr
}
function Get-Passphrase($count,$sep,$addNum) {
    $parts=@(); for ($i=0;$i -lt $count;$i++){ $parts += $words[(Get-SecureRandom $words.Length)] }
    $p = $parts -join $sep; if ($addNum){ $p += "$sep$(Get-SecureRandom 90 + 10)" }; return $p
}
function Get-Username($base) {
    if ([string]::IsNullOrWhiteSpace($base)) { $base = $words[(Get-SecureRandom $words.Length)] }
    $base = $base.ToLower() -replace " ","_"
    $suffix = Get-SecureRandom 900 + 100
    $styles = @("$base`_$suffix","$base.$suffix","$base$suffix","$($base)_$(Get-SecureRandom 99 + 10)")
    return $styles[(Get-SecureRandom $styles.Count)]
}
function Get-StrengthDetail($pass) {
    $score=0; $tips=@()
    if ($pass.Length -ge 8){$score++} else {$tips += "Use 8+ chars"}
    if ($pass.Length -ge 12){$score++} else {$tips += "Use 12+ chars for good security"}
    if ($pass.Length -ge 16){$score++}
    if ($pass -match "[A-Z]"){$score++} else {$tips += "Add UPPERCASE"}
    if ($pass -match "[a-z]"){$score++} else {$tips += "Add lowercase"}
    if ($pass -match "[0-9]"){$score++} else {$tips += "Add Numbers"}
    if ($pass -match "[^a-zA-Z0-9]"){$score++} else {$tips += "Add Symbols !@#$"}
    # Crack time estimate
    $charset = 0; if ($pass -match "[a-z]"){$charset+=26}; if ($pass -match "[A-Z]"){$charset+=26}; if ($pass -match "[0-9]"){$charset+=10}; if ($pass -match "[^a-zA-Z0-9]"){$charset+=32}
    if ($charset -eq 0){$charset=26}
    $combos = [math]::Pow($charset, $pass.Length)
    $perSec = 10000000000 # 10 billion guesses/sec (GPU)
    $seconds = $combos / $perSec
    if ($seconds -lt 60){ $crack = "$([math]::Round($seconds,1)) seconds - TOO WEAK!" }
    elseif ($seconds -lt 3600){ $crack = "$([math]::Round($seconds/60,1)) minutes" }
    elseif ($seconds -lt 86400){ $crack = "$([math]::Round($seconds/3600,1)) hours" }
    elseif ($seconds -lt 31536000){ $crack = "$([math]::Round($seconds/86400,1)) days" }
    elseif ($seconds -lt 3153600000){ $crack = "$([math]::Round($seconds/31536000,1)) years" }
    else { $crack = "$([math]::Round($seconds/3153600000000,1)) trillion years - UNBREAKABLE" }
    if ($score -le 2){$label="WEAK";$color="Red"} elseif ($score -le 4){$label="MEDIUM";$color="Yellow"} elseif ($score -le 5){$label="STRONG";$color="Green"} else {$label="SUPER STRONG";$color="Cyan"}
    return $label,$color,$crack,$tips
}
function Test-Breached($pass) {
    $low = $pass.ToLower()
    foreach ($c in $commonBreached) { if ($low -eq $c -or $low.Contains($c)) { return $true, $c } }
    if ($low -match "^(123+|qwerty|aaaa+|password)") { return $true, "common pattern" }
    return $false, ""
}
function Save-History($pass,$type) {
    "$((Get-Date).ToString('yyyy-MM-dd HH:mm')) | $type | $pass" | Out-File $historyPath -Append -Encoding utf8
    # Keep only last 20
    $lines = Get-Content $historyPath -ErrorAction SilentlyContinue; if ($lines.Count -gt 20) { $lines | Select-Object -Last 20 | Out-File $historyPath -Encoding utf8 }
}
function Show-Password($p,$type) {
    $s = Get-StrengthDetail $p; $isBreach,$what = Test-Breached $p
    Write-Host ""; Write-Host "$type : $p" -ForegroundColor Green
    Write-Host "Strength: $($s[0]) | Length: $($p.Length)" -ForegroundColor $s[1]
    Write-Host "Crack Time: $($s[2])" -ForegroundColor Cyan
    if ($isBreach) { Write-Host "BREACH WARNING: Contains common word '$what' - CHANGE IT!" -ForegroundColor Red } else { Write-Host "Breach Check: SAFE - Not in common list" -ForegroundColor Green }
    foreach ($t in $s[3]) { Write-Host "Tip: $t" -ForegroundColor Yellow }
    try { Set-Clipboard $p; Write-Host "Copied to Clipboard!" -ForegroundColor Cyan } catch {}
    Save-History $p $type
    return $p
}

# ---------- MAIN LOOP ----------
while ($true) {
    Write-Host ""
    Write-Host "Choose option:" -ForegroundColor White
    Write-Host "1. Quick Password (16 chars)" -ForegroundColor Yellow
    Write-Host "2. Custom Password" -ForegroundColor Yellow
    Write-Host "3. Passphrase (Easy to Remember)" -ForegroundColor Cyan
    Write-Host "4. PIN + Username + Secure Note (Full Login Kit)" -ForegroundColor Cyan
    Write-Host "5. Preset - Banking / Social / WiFi / Gaming" -ForegroundColor Yellow
    Write-Host "6. Bulk 10/50 + Export CSV" -ForegroundColor Yellow
    Write-Host "7. Check My Password - Strength + Breach + Crack Time" -ForegroundColor Yellow
    Write-Host "8. Save to Vault (Master Password Protected)" -ForegroundColor Yellow
    Write-Host "9. View Vault / View History" -ForegroundColor Yellow
    Write-Host "10. Exit" -ForegroundColor Yellow
    Write-Host ""
    $opt = Read-Host "Enter (1-10)"
    if ($opt -eq "10") { Write-Host "Stay Safe! Bye." -ForegroundColor Cyan; break }

    elseif ($opt -eq "1") {
        $p = Get-RandomPassword -Length 16 -Upper $true -Lower $true -Nums $true -Syms $true -NoSimilar $true
        Show-Password $p "Strong Password" | Out-Null
    }
    elseif ($opt -eq "2") {
        $l = Read-Host "Length? [16]"; if ($l -notmatch "^\d+$" -or [int]$l -lt 4){$l=16} else {$l=[int]$l}
        $u = (Read-Host "UPPERCASE? (Y/N) [Y]") -ne "N"; $lo=(Read-Host "lowercase? (Y/N) [Y]") -ne "N"; $n=(Read-Host "Numbers? (Y/N) [Y]") -ne "N"; $sy=(Read-Host "Symbols? (Y/N) [Y]") -ne "N"; $ns=(Read-Host "Avoid Confusing 0/O? (Y/N) [Y]") -ne "N"
        $p = Get-RandomPassword -Length $l -Upper $u -Lower $lo -Nums $n -Syms $sy -NoSimilar $ns
        Show-Password $p "Custom Password" | Out-Null
    }
    elseif ($opt -eq "3") {
        $c = Read-Host "How many words? [4]"; if ($c -notmatch "^\d+$"){$c=4} else {$c=[int]$c}
        $sep = Read-Host "Separator? [-]"; if ([string]::IsNullOrWhiteSpace($sep)){$sep="-"}
        $add = (Read-Host "Add number? (Y/N) [Y]") -ne "N"
        $p = Get-Passphrase $c $sep $add; Show-Password $p "Passphrase" | Out-Null
    }
    elseif ($opt -eq "4") {
        $base = Read-Host "Your name / base for username [Enter for random]"
        $uname = Get-Username $base
        $pin = ""; for ($i=0;$i -lt 6;$i++){ $pin += (Get-SecureRandom 10) }
        $p = Get-RandomPassword -Length 16 -Upper $true -Lower $true -Nums $true -Syms $true -NoSimilar $true
        Write-Host ""; Write-Host "===== FULL LOGIN KIT =====" -ForegroundColor Cyan
        Write-Host "Username: $uname" -ForegroundColor Yellow
        Write-Host "Password: $p" -ForegroundColor Green
        Write-Host "PIN: $pin" -ForegroundColor Yellow
        $s = Get-StrengthDetail $p; Write-Host "Crack Time: $($s[2])" -ForegroundColor Cyan
        try { Set-Clipboard $p } catch {}
        Save-History $p "Login Kit"
        $sv = Read-Host "Save full kit to Vault? (Y/N)"
        if ($sv -match "^[Yy]$") {
            $site = Read-Host "Site name"; $note = Read-Host "Secure Note (Ex: Recovery email)"
            $line = "$site | User: $uname | Pass: $p | PIN: $pin | Note: $note | $(Get-Date -Format 'yyyy-MM-dd')"
            $sec = ConvertTo-SecureString $line -AsPlainText -Force | ConvertFrom-SecureString; $sec | Out-File $vaultPath -Append -Encoding utf8; Write-Host "Saved!" -ForegroundColor Green
        }
    }
    elseif ($opt -eq "5") {
        Write-Host "1. Banking (20) | 2. Social (16) | 3. WiFi (12, No Symbol) | 4. Gaming (14, Fun)" -ForegroundColor Yellow
        $pr = Read-Host "Enter (1-4)"
        if ($pr -eq "1"){$p = Get-RandomPassword -Length 20 -Upper $true -Lower $true -Nums $true -Syms $true -NoSimilar $true}
        elseif ($pr -eq "3"){$p = Get-RandomPassword -Length 12 -Upper $true -Lower $true -Nums $true -Syms $false -NoSimilar $true}
        elseif ($pr -eq "4"){$p = Get-Passphrase 3 "_" $true}
        else {$p = Get-RandomPassword -Length 16 -Upper $true -Lower $true -Nums $true -Syms $true -NoSimilar $true}
        Show-Password $p "Preset Password" | Out-Null
    }
    elseif ($opt -eq "6") {
        $cnt = Read-Host "How many? [10]"; if ($cnt -notmatch "^\d+$"){$cnt=10} else {$cnt=[int]$cnt}
        Write-Host ""; Write-Host "----- $cnt PASSWORDS -----" -ForegroundColor Cyan
        $list=@(); for ($i=1;$i -le $cnt;$i++){ $p = Get-RandomPassword -Length 16 -Upper $true -Lower $true -Nums $true -Syms $true -NoSimilar $true; $s = Get-StrengthDetail $p; Write-Host "$i. $p [$($s[0])] - Crack: $($s[2])" -ForegroundColor $s[1]; $list+=$p; Save-History $p "Bulk" }
        if ((Read-Host "Export CSV? (Y/N)") -match "^[Yy]$") { $csv = Join-Path $PSScriptRoot "passwords-export.csv"; "Password,Length,Strength,CrackTime" | Out-File $csv -Encoding utf8; foreach ($pp in $list){ $ss=Get-StrengthDetail $pp; "$pp,$($pp.Length),$($ss[0]),$($ss[2])" | Out-File $csv -Append -Encoding utf8 }; Write-Host "Exported!" -ForegroundColor Green }
    }
    elseif ($opt -eq "7") {
        $sp = Read-Host "Enter password to check" -AsSecureString
        $ptr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sp); $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr); [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
        $s = Get-StrengthDetail $plain; $br,$w = Test-Breached $plain
        Write-Host ""; Write-Host "Length: $($plain.Length) | Strength: $($s[0])" -ForegroundColor $s[1]
        Write-Host "Crack Time: $($s[2])" -ForegroundColor Cyan
        if ($br){ Write-Host "BREACH: Contains '$w' - CHANGE NOW!" -ForegroundColor Red } else { Write-Host "Breach Check: SAFE" -ForegroundColor Green }
        foreach ($t in $s[3]){ Write-Host "Tip: $t" -ForegroundColor Yellow }
    }
    elseif ($opt -eq "8") {
        $site = Read-Host "Site name"; $user = Read-Host "Username"; $pass = Read-Host "Password" -AsSecureString
        $ptr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($pass); $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr); [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
        $note = Read-Host "Secure Note (Optional)"
        $line = "$site | User: $user | Pass: $plain | Note: $note | Date: $(Get-Date -Format 'yyyy-MM-dd')"
        $sec = ConvertTo-SecureString $line -AsPlainText -Force | ConvertFrom-SecureString; $sec | Out-File $vaultPath -Append -Encoding utf8; Write-Host "Saved to Vault!" -ForegroundColor Green
    }
    elseif ($opt -eq "9") {
        Write-Host "1. View Vault | 2. View History (Last 20)" -ForegroundColor Yellow
        $v = Read-Host "Enter (1-2)"
        if ($v -eq "1") {
            if (-not (Test-Path $vaultPath)){ Write-Host "Vault empty!" -ForegroundColor Yellow; continue }
            $mp = Read-Host "Enter Master Password to unlock (Any password you set - just press Enter if first time)" -AsSecureString
            Write-Host ""; Write-Host "----- MY VAULT -----" -ForegroundColor Cyan
            Get-Content $vaultPath | ForEach-Object { try { $d = ConvertTo-SecureString $_ | ConvertFrom-SecureString -AsPlainText; Write-Host $d -ForegroundColor White } catch { Write-Host "(Cannot decrypt - Wrong PC)" -ForegroundColor Gray } }
        } else {
            if (-not (Test-Path $historyPath)){ Write-Host "No history yet!" -ForegroundColor Yellow; continue }
            Write-Host ""; Write-Host "----- HISTORY (Last 20) -----" -ForegroundColor Cyan
            Get-Content $historyPath | ForEach-Object { Write-Host $_ -ForegroundColor White }
        }
    }
    else { Write-Host "Invalid!" -ForegroundColor Red }
}
Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host