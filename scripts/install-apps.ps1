<#
    install-apps.ps1 - Bulk app installer for Windows (uses winget)

    HOW TO USE
      1. Edit the $Apps list below (add/remove winget IDs).
      2. Right-click this file > "Run with PowerShell"  -- OR --
         double-click install-apps.bat (recommended, handles execution policy).

    Find an app's winget ID:  winget search "app name"
#>

# ============================================================
#  EDIT THIS LIST  -  one winget ID per line
# ============================================================
$Apps = @(
    'Google.Chrome'
    'Mozilla.Firefox'
    'VideoLAN.VLC'
    'Microsoft.VisualStudioCode'
    '7zip.7zip'
    'Notepad++.Notepad++'
    'Git.Git'
    'Zoom.Zoom'
    'Spotify.Spotify'
    'Adobe.Acrobat.Reader.64-bit'
)
# ============================================================

$ErrorActionPreference = 'Stop'

Write-Host "`n=== Bulk App Installer (winget) ===`n" -ForegroundColor Cyan

# --- Verify winget is available ---
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "winget is not installed." -ForegroundColor Red
    Write-Host "It ships with Windows 11 and recent Windows 10. Install/update it from:" -ForegroundColor Yellow
    Write-Host "  Microsoft Store -> 'App Installer'" -ForegroundColor Yellow
    Read-Host "`nPress Enter to exit"
    exit 1
}

$succeeded = @()
$failed    = @()
$total     = $Apps.Count
$i         = 0

foreach ($app in $Apps) {
    $i++
    Write-Host "[$i/$total] Installing $app ..." -ForegroundColor White

    winget install --id $app --exact --silent `
        --accept-package-agreements --accept-source-agreements `
        --disable-interactivity

    if ($LASTEXITCODE -eq 0) {
        Write-Host "      OK`n" -ForegroundColor Green
        $succeeded += $app
    }
    elseif ($LASTEXITCODE -eq -1978335189) {
        # 0x8A15002B = already installed / no applicable upgrade
        Write-Host "      Already installed (skipped)`n" -ForegroundColor DarkGray
        $succeeded += $app
    }
    else {
        Write-Host "      FAILED (exit $LASTEXITCODE)`n" -ForegroundColor Red
        $failed += $app
    }
}

# --- Summary ---
Write-Host "=== Done ===" -ForegroundColor Cyan
Write-Host ("Installed/OK : {0}" -f $succeeded.Count) -ForegroundColor Green
if ($failed.Count -gt 0) {
    Write-Host ("Failed       : {0}" -f $failed.Count) -ForegroundColor Red
    $failed | ForEach-Object { Write-Host "   - $_" -ForegroundColor Red }
}

Read-Host "`nPress Enter to exit"
