<#
    AppInstaller.ps1 - Windows bulk app installer with a GUI (winget-powered)

    Tick the apps you want, click "Install Selected". winget pulls each one
    from its official source and installs it silently.

    RUN IT:  double-click AppInstaller.bat (elevates to admin automatically)
             or right-click this file > Run with PowerShell.

    ADD APPS: add a line to the $Catalog list below.
              Find an app's ID with:  winget search "app name"
#>

# ============================================================
#  APP CATALOG  -  Category | Display name | winget ID
#  Add or remove lines freely.
# ============================================================
$Catalog = @(
    [pscustomobject]@{ Cat='Browsers';  Name='Google Chrome';         Id='Google.Chrome' }
    [pscustomobject]@{ Cat='Browsers';  Name='Mozilla Firefox';       Id='Mozilla.Firefox' }
    [pscustomobject]@{ Cat='Browsers';  Name='Brave';                 Id='Brave.Brave' }

    [pscustomobject]@{ Cat='Media';     Name='VLC Media Player';      Id='VideoLAN.VLC' }
    [pscustomobject]@{ Cat='Media';     Name='Spotify';               Id='Spotify.Spotify' }
    [pscustomobject]@{ Cat='Media';     Name='OBS Studio';            Id='OBSProject.OBSStudio' }
    [pscustomobject]@{ Cat='Media';     Name='Audacity';              Id='Audacity.Audacity' }
    [pscustomobject]@{ Cat='Media';     Name='GIMP';                  Id='GIMP.GIMP' }

    [pscustomobject]@{ Cat='Developer'; Name='Visual Studio Code';    Id='Microsoft.VisualStudioCode' }
    [pscustomobject]@{ Cat='Developer'; Name='Git';                   Id='Git.Git' }
    [pscustomobject]@{ Cat='Developer'; Name='Node.js (LTS)';         Id='OpenJS.NodeJS.LTS' }
    [pscustomobject]@{ Cat='Developer'; Name='Python 3';              Id='Python.Python.3.12' }
    [pscustomobject]@{ Cat='Developer'; Name='Windows Terminal';      Id='Microsoft.WindowsTerminal' }
    [pscustomobject]@{ Cat='Developer'; Name='Notepad++';             Id='Notepad++.Notepad++' }

    [pscustomobject]@{ Cat='Utilities'; Name='7-Zip';                 Id='7zip.7zip' }
    [pscustomobject]@{ Cat='Utilities'; Name='PowerToys';            Id='Microsoft.PowerToys' }
    [pscustomobject]@{ Cat='Utilities'; Name='Everything (search)';   Id='voidtools.Everything' }
    [pscustomobject]@{ Cat='Utilities'; Name='ShareX';               Id='ShareX.ShareX' }

    [pscustomobject]@{ Cat='Comms';     Name='Zoom';                  Id='Zoom.Zoom' }
    [pscustomobject]@{ Cat='Comms';     Name='Discord';               Id='Discord.Discord' }
    [pscustomobject]@{ Cat='Comms';     Name='Slack';                 Id='SlackTechnologies.Slack' }
    [pscustomobject]@{ Cat='Comms';     Name='Telegram';             Id='Telegram.TelegramDesktop' }

    [pscustomobject]@{ Cat='Office';    Name='Acrobat Reader';        Id='Adobe.Acrobat.Reader.64-bit' }
    [pscustomobject]@{ Cat='Office';    Name='LibreOffice';           Id='TheDocumentFoundation.LibreOffice' }
)
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# --- winget check ---
$hasWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)

# ---------- Build the form ----------
$form = New-Object System.Windows.Forms.Form
$form.Text = 'App Installer'
$form.Size = New-Object System.Drawing.Size(560, 640)
$form.StartPosition = 'CenterScreen'
$form.MinimumSize = New-Object System.Drawing.Size(480, 500)
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

# App icon (title bar + taskbar). When compiled to .exe, pull the icon the exe
# already carries; when run as a .ps1, load appicon.ico from the script folder.
try {
    $exePath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    if ($exePath -match '\.exe$' -and $exePath -notmatch 'powershell|pwsh') {
        $form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exePath)
    }
    elseif ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'appicon.ico'))) {
        $form.Icon = New-Object System.Drawing.Icon((Join-Path $PSScriptRoot 'appicon.ico'))
    }
} catch {
    # A missing or unreadable icon is cosmetic and must never stop the
    # installer from opening, so this is swallowed deliberately rather than
    # by accident. Recorded at verbose level so it is still discoverable.
    Write-Verbose ("Could not load window icon: {0}" -f $_.Exception.Message)
}

# Title
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = 'Select apps to install'
$lblTitle.Font = New-Object System.Drawing.Font('Segoe UI', 13, [System.Drawing.FontStyle]::Bold)
$lblTitle.Location = New-Object System.Drawing.Point(12, 10)
$lblTitle.AutoSize = $true
$form.Controls.Add($lblTitle)

# Search box
$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.Location = New-Object System.Drawing.Point(14, 44)
$txtSearch.Size = New-Object System.Drawing.Size(360, 26)
$txtSearch.Anchor = 'Top,Left,Right'
$form.Controls.Add($txtSearch)

$lblSearch = New-Object System.Windows.Forms.Label
$lblSearch.Text = 'Filter...'
$lblSearch.ForeColor = [System.Drawing.Color]::Gray
$lblSearch.Location = New-Object System.Drawing.Point(380, 47)
$lblSearch.AutoSize = $true
$lblSearch.Anchor = 'Top,Right'
$form.Controls.Add($lblSearch)

# Checked list
$clb = New-Object System.Windows.Forms.CheckedListBox
$clb.Location = New-Object System.Drawing.Point(14, 78)
$clb.Size = New-Object System.Drawing.Size(516, 230)
$clb.CheckOnClick = $true
$clb.Anchor = 'Top,Left,Right'
$clb.IntegralHeight = $false
$clb.FormattingEnabled = $true
$form.Controls.Add($clb)

# Backing list, sorted by category then name
$sorted = $Catalog | Sort-Object Cat, Name
# $script:visibleApps runs parallel to $clb.Items so a checked row maps back to its app
$script:visibleApps = @()
function Show-AppList([string]$filter) {
    $clb.BeginUpdate()
    # remember which IDs are currently checked
    $checkedIds = @()
    foreach ($i in $clb.CheckedIndices) { $checkedIds += $script:visibleApps[$i].Id }
    $clb.Items.Clear()
    $script:visibleApps = @()
    foreach ($app in $sorted) {
        $display = "[$($app.Cat)]  $($app.Name)"
        # Matched as literal text, not as a wildcard pattern. Every row reads
        # "[Category]  Name", so typing "[" to filter by category is the obvious
        # thing to try, and -like threw a WildcardPatternException on the
        # unclosed bracket. IndexOf keeps -like's case-insensitive behaviour.
        if ([string]::IsNullOrWhiteSpace($filter) -or
            $display.IndexOf($filter, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 -or
            $app.Id.IndexOf($filter, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $idx = $clb.Items.Add($display)
            $script:visibleApps += $app
            if ($checkedIds -contains $app.Id) { $clb.SetItemChecked($idx, $true) }
        }
    }
    $clb.EndUpdate()
}
Show-AppList ''

$txtSearch.Add_TextChanged({ Show-AppList $txtSearch.Text })

# Select all / clear buttons
$btnAll = New-Object System.Windows.Forms.Button
$btnAll.Text = 'Select all'
$btnAll.Location = New-Object System.Drawing.Point(14, 316)
$btnAll.Size = New-Object System.Drawing.Size(90, 30)
$btnAll.Anchor = 'Top,Left'
$btnAll.Add_Click({ for ($i=0; $i -lt $clb.Items.Count; $i++) { $clb.SetItemChecked($i, $true) } })
$form.Controls.Add($btnAll)

$btnNone = New-Object System.Windows.Forms.Button
$btnNone.Text = 'Clear'
$btnNone.Location = New-Object System.Drawing.Point(110, 316)
$btnNone.Size = New-Object System.Drawing.Size(90, 30)
$btnNone.Anchor = 'Top,Left'
$btnNone.Add_Click({ for ($i=0; $i -lt $clb.Items.Count; $i++) { $clb.SetItemChecked($i, $false) } })
$form.Controls.Add($btnNone)

# Progress bar
$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(14, 356)
$progress.Size = New-Object System.Drawing.Size(516, 16)
$progress.Anchor = 'Top,Left,Right'
$form.Controls.Add($progress)

# Log box
$log = New-Object System.Windows.Forms.TextBox
$log.Location = New-Object System.Drawing.Point(14, 382)
$log.Size = New-Object System.Drawing.Size(516, 170)
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = 'Vertical'
$log.BackColor = [System.Drawing.Color]::FromArgb(30,30,30)
$log.ForeColor = [System.Drawing.Color]::Gainsboro
$log.Font = New-Object System.Drawing.Font('Consolas', 9)
$log.Anchor = 'Top,Bottom,Left,Right'
$form.Controls.Add($log)

function Write-Log([string]$msg) {
    $log.AppendText($msg + "`r`n")
    $log.SelectionStart = $log.Text.Length
    $log.ScrollToCaret()
    [System.Windows.Forms.Application]::DoEvents()
}

# Install button
$btnInstall = New-Object System.Windows.Forms.Button
$btnInstall.Text = 'Install Selected'
$btnInstall.Location = New-Object System.Drawing.Point(14, 562)
$btnInstall.Size = New-Object System.Drawing.Size(516, 38)
$btnInstall.Anchor = 'Bottom,Left,Right'
$btnInstall.BackColor = [System.Drawing.Color]::FromArgb(0,120,215)
$btnInstall.ForeColor = [System.Drawing.Color]::White
$btnInstall.FlatStyle = 'Flat'
$btnInstall.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnInstall)

$btnInstall.Add_Click({
    if (-not $hasWinget) {
        [System.Windows.Forms.MessageBox]::Show(
            "winget is not installed. Get 'App Installer' from the Microsoft Store, then reopen this app.",
            'winget missing','OK','Warning') | Out-Null
        return
    }
    $selected = @(foreach ($i in $clb.CheckedIndices) { $script:visibleApps[$i] })
    if ($selected.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show('Tick at least one app first.','Nothing selected','OK','Information') | Out-Null
        return
    }

    $btnInstall.Enabled = $false; $btnAll.Enabled = $false; $btnNone.Enabled = $false
    $log.Clear()
    $progress.Minimum = 0; $progress.Maximum = $selected.Count; $progress.Value = 0
    $ok = 0; $fail = 0

    foreach ($app in $selected) {
        Write-Log ("Installing {0}  ({1}) ..." -f $app.Name, $app.Id)
        $out = winget install --id $app.Id --exact --silent `
                 --accept-package-agreements --accept-source-agreements `
                 --disable-interactivity 2>&1 | Out-String
        if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq -1978335189) {
            if ($LASTEXITCODE -eq -1978335189) { Write-Log "   already installed / up to date" }
            else { Write-Log "   OK" }
            $ok++
        } else {
            Write-Log ("   FAILED (exit {0})" -f $LASTEXITCODE)
            # winget's own message explains the failure; the exit code on its
            # own rarely does. This output was captured and then discarded.
            $detail = ($out -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 3) -join ' | '
            if ($detail) { Write-Log ("   {0}" -f $detail) }
            $fail++
        }
        $progress.Value++
    }

    Write-Log ""
    Write-Log ("Done.  {0} succeeded, {1} failed." -f $ok, $fail)
    $btnInstall.Enabled = $true; $btnAll.Enabled = $true; $btnNone.Enabled = $true
    [System.Windows.Forms.MessageBox]::Show(
        ("Finished.`n`nSucceeded: {0}`nFailed: {1}" -f $ok, $fail),
        'App Installer','OK','Information') | Out-Null
})

if (-not $hasWinget) {
    Write-Log 'WARNING: winget not found. Install "App Installer" from the Microsoft Store.'
}

[void]$form.ShowDialog()
