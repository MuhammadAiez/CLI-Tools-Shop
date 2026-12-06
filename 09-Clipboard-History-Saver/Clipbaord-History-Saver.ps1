# Clipboard History Saver - v3.0 - ULTIMATE EDITION
# PIN | Categories | Auto-Start | Export | Stats | Search

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "   CLIPBOARD HISTORY SAVER - v3.0 ULTIMATE" -ForegroundColor Yellow
Write-Host "   PIN | Categories | Auto-Start | Export" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

Add-Type -AssemblyName System.Windows.Forms
$historyFile = Join-Path $PSScriptRoot "clipboard-history.txt"
$pinnedFile = Join-Path $PSScriptRoot "clipboard-pinned.txt"
if (-not (Test-Path $historyFile)) { New-Item $historyFile -Force | Out-Null }
if (-not (Test-Path $pinnedFile)) { New-Item $pinnedFile -Force | Out-Null }

function Get-ClipboardTextSafe {
    try { if ([System.Windows.Forms.Clipboard]::ContainsText()) { return [System.Windows.Forms.Clipboard]::GetText() } } catch { return $null }
    return $null
}
function Get-Category($text) {
    if ($text -match "https?://|www\.") { return "LINK" }
    if ($text -match "^\s*(function|const|let|var|if|for|class|def|import|#include|<html|<div|SELECT|INSERT)" -or $text -match ";\s*$" -and $text.Length -gt 30) { return "CODE" }
    if ($text -match "^\S+@\S+\.\S+$") { return "EMAIL" }
    if ($text -match "^\d{10,15}$" -or $text -match "^\+?\d[\d\s-]{9,}$") { return "NUMBER" }
    if ($text.Length -gt 200) { return "LONG TEXT" }
    return "TEXT"
}
function Get-CategoryColor($cat) {
    switch ($cat) { "LINK" { return "Cyan" } "CODE" { return "Magenta" } "EMAIL" { return "Yellow" } "NUMBER" { return "Green" } "LONG TEXT" { return "DarkYellow" } default { return "White" } }
}
function Parse-Entry($line) {
    # Format: [DATE] | [CATEGORY] | TEXT
    if ($line -match "^\[(.*?)\] \| \[(.*?)\] \| (.*)$") { return @{ Date=$Matches[1]; Cat=$Matches[2]; Text=$Matches[3]; Raw=$line } }
    elseif ($line -match "^\[(.*?)\] \| (.*)$") { return @{ Date=$Matches[1]; Cat="TEXT"; Text=$Matches[2]; Raw=$line } }
    else { return @{ Date=""; Cat="TEXT"; Text=$line; Raw=$line } }
}

function Show-Stats {
    $all = Get-Content $historyFile -ErrorAction SilentlyContinue
    $pinned = Get-Content $pinnedFile -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne "" }
    Write-Host "History: $($all.Count) items | Pinned: $($pinned.Count) items" -ForegroundColor Cyan
    if ($all.Count -gt 0) {
        $cats = @{}
        foreach ($l in $all) { $p = Parse-Entry $l; $cats[$p.Cat] = ($cats[$p.Cat] + 1) }
        Write-Host "Categories: " -NoNewline -ForegroundColor White
        foreach ($k in $cats.Keys) { Write-Host "$k:$($cats[$k]) " -NoNewline -ForegroundColor (Get-CategoryColor $k) }
        Write-Host ""
    }
}

function Show-List($lines, $title) {
    if ($lines.Count -eq 0) { Write-Host "$title is empty!" -ForegroundColor Yellow; return @() }
    Write-Host ""
    Write-Host "----- $title (Newest First) -----" -ForegroundColor Cyan
    $recent = @()
    for ($j = $lines.Count - 1; $j -ge [Math]::Max(0, $lines.Count - 30); $j--) { $recent += $lines[$j] }
    $i=1
    foreach ($r in $recent) {
        $p = Parse-Entry $r
        $short = $p.Text; if ($short.Length -gt 75) { $short = $short.Substring(0,75)+"..." }
        Write-Host "$i. [$($p.Cat)] $short" -ForegroundColor (Get-CategoryColor $p.Cat)
        Write-Host "   $($p.Date)" -ForegroundColor DarkGray
        $i++
    }
    Write-Host "---------------------------------------" -ForegroundColor Cyan
    return $recent
}

# ---------- MAIN LOOP ----------
while ($true) {
    Show-Stats
    Write-Host ""
    Write-Host "Choose option:" -ForegroundColor White
    Write-Host "1. START Watching (Live - Copy karo, auto save)" -ForegroundColor Cyan
    Write-Host "2. View History" -ForegroundColor Yellow
    Write-Host "3. View PINNED / Favorites" -ForegroundColor Yellow
    Write-Host "4. Search History" -ForegroundColor Yellow
    Write-Host "5. Filter by Category (LINK / CODE / EMAIL / NUMBER)" -ForegroundColor Yellow
    Write-Host "6. Copy Item Back (By Number)" -ForegroundColor Yellow
    Write-Host "7. PIN Item (Favorite - Never Delete)" -ForegroundColor Cyan
    Write-Host "8. UNPIN Item" -ForegroundColor Yellow
    Write-Host "9. Export History (HTML / TXT)" -ForegroundColor Yellow
    Write-Host "10. Setup AUTO-START - PC on hote hi watching start" -ForegroundColor Cyan
    Write-Host "11. Clear History (Pinned SAFE rahega)" -ForegroundColor Yellow
    Write-Host "12. Exit" -ForegroundColor Yellow
    Write-Host ""
    $opt = Read-Host "Enter (1-12)"

    if ($opt -eq "12") { Write-Host "Bye! History saved." -ForegroundColor Cyan; break }

    elseif ($opt -eq "1") {
        Write-Host ""; Write-Host "WATCHING CLIPBOARD..." -ForegroundColor Green
        Write-Host "Copy karo (Ctrl+C), ye auto save karega. Rokne ke liye Ctrl+C dabao." -ForegroundColor White
        Write-Host "----------------------------------------------" -ForegroundColor Cyan
        $lastClip = Get-ClipboardTextSafe
        try {
            while ($true) {
                Start-Sleep -Milliseconds 500
                $current = Get-ClipboardTextSafe
                if ($current -and $current -ne $lastClip -and $current.Trim() -ne "") {
                    $lastClip = $current
                    $singleLine = $current -replace "`r`n"," | " -replace "`n"," | "
                    if ($singleLine.Length -gt 800) { $singleLine = $singleLine.Substring(0,800) }
                    $cat = Get-Category $current
                    $entry = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm')] | [$cat] | $singleLine"
                    $lastLine = Get-Content $historyFile -Tail 1 -ErrorAction SilentlyContinue
                    if ($lastLine -notmatch [regex]::Escape($singleLine)) {
                        $entry | Out-File $historyFile -Append -Encoding utf8
                        $short = $singleLine; if ($short.Length -gt 60) { $short = $short.Substring(0,60)+"..." }
                        Write-Host "[$(Get-Date -Format 'HH:mm:ss')] [$cat] Saved: $short" -ForegroundColor (Get-CategoryColor $cat)
                    }
                    $all = Get-Content $historyFile -ErrorAction SilentlyContinue
                    if ($all.Count -gt 500) { $all | Select-Object -Last 500 | Out-File $historyFile -Encoding utf8 }
                }
            }
        } catch { Write-Host ""; Write-Host "Watching stopped. Back to menu..." -ForegroundColor Yellow }
    }
    elseif ($opt -eq "2") { $all = Get-Content $historyFile -ErrorAction SilentlyContinue; Show-List $all "CLIPBOARD HISTORY" | Out-Null }
    elseif ($opt -eq "3") { $pin = Get-Content $pinnedFile -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne "" }; Show-List $pin "PINNED / FAVORITES" | Out-Null }
    elseif ($opt -eq "4") {
        $kw = Read-Host "Enter keyword"
        if ([string]::IsNullOrWhiteSpace($kw)) { Write-Host "Empty!" -ForegroundColor Red; continue }
        $found = Get-Content $historyFile -ErrorAction SilentlyContinue | Where-Object { $_ -match [regex]::Escape($kw) }
        $foundPin = Get-Content $pinnedFile -ErrorAction SilentlyContinue | Where-Object { $_ -match [regex]::Escape($kw) }
        $total = @($found) + @($foundPin)
        if ($total.Count -eq 0) { Write-Host "No match for '$kw'" -ForegroundColor Yellow }
        else { Write-Host ""; Write-Host "Found $($total.Count) matches:" -ForegroundColor Green; $i=1; foreach ($f in $total | Select-Object -Last 20) { $p = Parse-Entry $f; $s = $p.Text; if ($s.Length -gt 80) { $s = $s.Substring(0,80)+"..." }; Write-Host "$i. [$($p.Cat)] $s" -ForegroundColor (Get-CategoryColor $p.Cat); $i++ } }
    }
    elseif ($opt -eq "5") {
        $catIn = Read-Host "Enter Category (LINK / CODE / EMAIL / NUMBER / TEXT / LONG TEXT)"
        $catIn = $catIn.ToUpper()
        $found = Get-Content $historyFile -ErrorAction SilentlyContinue | Where-Object { (Parse-Entry $_).Cat -eq $catIn }
        if ($found.Count -eq 0) { Write-Host "No items in $catIn" -ForegroundColor Yellow } else { Show-List $found "CATEGORY: $catIn" | Out-Null }
    }
    elseif ($opt -eq "6") {
        $all = Get-Content $historyFile -ErrorAction SilentlyContinue
        if ($all.Count -eq 0) { Write-Host "History empty!" -ForegroundColor Yellow; continue }
        $recent = Show-List $all "Choose to Restore (1 = Newest)"
        $n = Read-Host "Enter number"
        if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $recent.Count) {
            $chosen = Parse-Entry $recent[[int]$n - 1]
            $text = $chosen.Text -replace " \| ", "`r`n"
            try { [System.Windows.Forms.Clipboard]::SetText($text); Write-Host "Copied back! Paste with Ctrl+V" -ForegroundColor Green } catch { Write-Host "Failed!" -ForegroundColor Red }
        } else { Write-Host "Invalid!" -ForegroundColor Red }
    }
    elseif ($opt -eq "7") {
        $all = Get-Content $historyFile -ErrorAction SilentlyContinue
        if ($all.Count -eq 0) { Write-Host "History empty!" -ForegroundColor Yellow; continue }
        $recent = Show-List $all "Choose to PIN (1 = Newest)"
        $n = Read-Host "Enter number to PIN"
        if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $recent.Count) {
            $chosen = $recent[[int]$n - 1]
            $existing = Get-Content $pinnedFile -ErrorAction SilentlyContinue
            if ($existing -contains $chosen) { Write-Host "Already Pinned!" -ForegroundColor Yellow } else { $chosen | Out-File $pinnedFile -Append -Encoding utf8; Write-Host "PINNED! Ab ye kabhi delete nahi hoga." -ForegroundColor Green }
        }
    }
    elseif ($opt -eq "8") {
        $pin = Get-Content $pinnedFile -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne "" }
        if ($pin.Count -eq 0) { Write-Host "No pinned items!" -ForegroundColor Yellow; continue }
        $recent = Show-List $pin "Choose to UNPIN"
        $n = Read-Host "Enter number to UNPIN"
        if ($n -match "^\d+$" -and [int]$n -ge 1 -and [int]$n -le $recent.Count) {
            $toRemove = $recent[[int]$n - 1]
            $pin | Where-Object { $_ -ne $toRemove } | Out-File $pinnedFile -Encoding utf8
            Write-Host "Unpinned!" -ForegroundColor Green
        }
    }
    elseif ($opt -eq "9") {
        Write-Host "1. Export as HTML | 2. Export as TXT" -ForegroundColor Yellow
        $ex = Read-Host "Enter (1-2)"
        $ts = Get-Date -Format "yyyy-MM-dd_HH-mm"
        $all = Get-Content $historyFile -ErrorAction SilentlyContinue
        $pin = Get-Content $pinnedFile -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne "" }
        if ($ex -eq "1") {
            $htmlFile = Join-Path $PSScriptRoot "clipboard-export-$ts.html"
            $html = "<html><head><title>Clipboard Export</title><style>body{font-family:Arial;padding:20px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:8px}th{background:#222;color:#fff}</style></head><body><h1>Clipboard History Export</h1><p>Date: $ts | Total: $($all.Count) | Pinned: $($pin.Count)</p><h2>Pinned</h2><table><tr><th>Date</th><th>Category</th><th>Text</th></tr>"
            foreach ($l in $pin) { $p = Parse-Entry $l; $html += "<tr><td>$($p.Date)</td><td>$($p.Cat)</td><td>$([System.Net.WebUtility]::HtmlEncode($p.Text))</td></tr>" }
            $html += "</table><h2>History</h2><table><tr><th>Date</th><th>Category</th><th>Text</th></tr>"
            foreach ($l in $all) { $p = Parse-Entry $l; $html += "<tr><td>$($p.Date)</td><td>$($p.Cat)</td><td>$([System.Net.WebUtility]::HtmlEncode($p.Text))</td></tr>" }
            $html += "</table></body></html>"
            $html | Out-File $htmlFile -Encoding utf8; Write-Host "Exported: clipboard-export-$ts.html" -ForegroundColor Green
        } else {
            $txtFile = Join-Path $PSScriptRoot "clipboard-export-$ts.txt"
            "CLIPBOARD EXPORT - $ts`r`nPINNED:`r`n$($pin -join "`r`n")`r`n`r`nHISTORY:`r`n$($all -join "`r`n")" | Out-File $txtFile -Encoding utf8; Write-Host "Exported: clipboard-export-$ts.txt" -ForegroundColor Green
        }
    }
    elseif ($opt -eq "10") {
        Write-Host ""; Write-Host "Setting up Auto-Start..." -ForegroundColor Cyan
        Write-Host "PC on hote hi Clipboard Watcher background me start hoga." -ForegroundColor White
        try {
            $scriptPath = $MyInvocation.MyCommand.Path
            $taskName = "ClipboardHistory-AutoStart"
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
            # Create a watcher script
            $watcher = Join-Path $PSScriptRoot "clipboard-watcher-auto.ps1"
            @"
Add-Type -AssemblyName System.Windows.Forms
`$historyFile = "$historyFile"
`$last = ""
while (`$true) {
  Start-Sleep -Milliseconds 500
  try {
    if ([System.Windows.Forms.Clipboard]::ContainsText()) {
      `$cur = [System.Windows.Forms.Clipboard]::GetText()
      if (`$cur -and `$cur -ne `$last -and `$cur.Trim() -ne "") {
        `$last = `$cur
        `$single = `$cur -replace "`r`n"," | " -replace "`n"," | "
        if (`$single.Length -gt 800) { `$single = `$single.Substring(0,800) }
        "[`$(Get-Date -Format 'yyyy-MM-dd HH:mm')] | [AUTO] | `$single" | Out-File `$historyFile -Append -Encoding utf8
      }
    }
  } catch {}
}
"@ | Out-File $watcher -Encoding utf8
            $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$watcher`""
            $trigger = New-ScheduledTaskTrigger -AtLogOn
            Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Description "Clipboard History Auto Watcher" | Out-Null
            Write-Host "SUCCESS! Auto-Start set!" -ForegroundColor Green
        } catch { Write-Host "Failed - Run as Admin! Error: $($_.Exception.Message)" -ForegroundColor Red }
    }
    elseif ($opt -eq "11") {
        $c = Read-Host "Clear History? Pinned SAFE rahega. (Y/N)"
        if ($c -match "^[Yy]$") { Clear-Content $historyFile; Write-Host "History cleared! Pinned saved." -ForegroundColor Green }
    }
    else { Write-Host "Invalid!" -ForegroundColor Red }
}

Write-Host "Press Enter to Exit..." -ForegroundColor Gray
Read-Host