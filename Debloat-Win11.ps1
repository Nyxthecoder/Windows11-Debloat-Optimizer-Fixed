
#Requires -Version 5.1
#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Conservative Windows 10/11 debloat and browser setup.

.DESCRIPTION
    Designed for elevated Windows PowerShell 5.1 (powershell.exe).
    Preview changes with -WhatIf.

    Browser installation uses WinGet.
    Edge removal uses the normal Windows/WinGet uninstall mechanism.
    WebView2 Runtime is deliberately preserved.

.PARAMETER Browser
    Prompt, None, Firefox, Vivaldi or Floorp.

.PARAMETER EdgeAction
    Prompt, Keep or Remove.

.PARAMETER DisableSearchIndexer
    Disables Windows Search. Breaks Start/Explorer search results.

.PARAMETER DisableXboxServices
    Disables Xbox services. Breaks some Xbox and Store-game functionality.

.PARAMETER DisableSysMain
    Disables SysMain. Only consider after measuring its impact.

.PARAMETER DisableTelemetryServices
    Disables DiagTrack and dmwappushservice.

.PARAMETER SkipRestorePoint
    Skips restore point creation.
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('Prompt', 'None', 'Firefox', 'Vivaldi', 'Floorp')]
    [string]$Browser = 'Prompt',

    [ValidateSet('Prompt', 'Keep', 'Remove')]
    [string]$EdgeAction = 'Prompt',

    [switch]$DisableSearchIndexer,
    [switch]$DisableXboxServices,
    [switch]$DisableSysMain,
    [switch]$DisableTelemetryServices,
    [switch]$SkipRestorePoint
)

if ($PSVersionTable.PSEdition -ne 'Desktop') {
    throw 'Run this in Windows PowerShell 5.1 (powershell.exe), not PowerShell 7.'
}

$ErrorActionPreference = 'Stop'
$failed = [System.Collections.Generic.List[string]]::new()

# ------------------------------------------------------------- helpers

function Invoke-Step {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Action
    )

    if (-not $PSCmdlet.ShouldProcess($Name, 'Execute')) {
        return
    }

    try {
        & $Action
        Write-Host "[ok]   $Name" -ForegroundColor Green
    }
    catch {
        Write-Warning "[fail] $Name : $($_.Exception.Message)"
        $failed.Add($Name)
    }
}

function Set-RegDword {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][int]$Value
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    New-ItemProperty -Path $Path -Name $Name `
        -PropertyType DWord -Value $Value -Force | Out-Null
}

function Invoke-WinGet {
    param(
        [Parameter(Mandatory)][string[]]$Arguments
    )

    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue

    if (-not $winget) {
        throw 'WinGet is unavailable. Install or update Microsoft App Installer.'
    }

    & $winget.Source @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "WinGet exited with code $LASTEXITCODE."
    }
}

# ------------------------------------------------------- user choices

$browserPackages = @{
    Firefox = 'Mozilla.Firefox'
    Vivaldi = 'Vivaldi.Vivaldi'
    Floorp  = 'Ablaze.Floorp'
}

if ($Browser -eq 'Prompt') {
    Write-Host "`nBrowser installation" -ForegroundColor Cyan
    Write-Host '[1] None'
    Write-Host '[2] Firefox'
    Write-Host '[3] Vivaldi'
    Write-Host '[4] Floorp'

    $choice = Read-Host 'Select browser (1-4)'

    $Browser = switch ($choice) {
        '1' { 'None' }
        '2' { 'Firefox' }
        '3' { 'Vivaldi' }
        '4' { 'Floorp' }
        default { 'None' }
    }
}

if ($EdgeAction -eq 'Prompt') {
    Write-Host "`nMicrosoft Edge" -ForegroundColor Cyan
    Write-Host '[1] Keep Edge'
    Write-Host '[2] Attempt normal uninstall'

    $choice = Read-Host 'Select action (1-2)'

    $EdgeAction = if ($choice -eq '2') {
        'Remove'
    }
    else {
        'Keep'
    }
}

# ------------------------------------------------------- restore point

if (-not $SkipRestorePoint) {
    Invoke-Step 'Create restore point' {
        Checkpoint-Computer -Description 'Before debloat' `
            -RestorePointType MODIFY_SETTINGS
    }
}

# ------------------------------------------------------- applications

$apps = @(
    'Microsoft.Office.OneNote'
    'Microsoft.BingWeather'
    'Microsoft.BingNews'
    'Microsoft.MicrosoftSolitaireCollection'
    'Microsoft.Microsoft3DViewer'
    'Microsoft.MSPaint'                  # Paint 3D
    'Microsoft.ZuneVideo'
    'Microsoft.ZuneMusic'
    'Microsoft.SkypeApp'
    'Microsoft.549981C3F5F10'             # Cortana
    'MicrosoftTeams'
    'MSTeams'
)

foreach ($app in $apps) {

    Invoke-Step "Remove installed app $app" {
        $packages = @(Get-AppxPackage -AllUsers -Name $app)

        if ($packages.Count -gt 0) {
            $packages | Remove-AppxPackage -AllUsers -ErrorAction Stop
        }
        else {
            Write-Verbose "$app is not installed."
        }
    }

    Invoke-Step "Remove provisioned app $app" {
        $packages = @(
            Get-AppxProvisionedPackage -Online |
                Where-Object { $_.DisplayName -eq $app }
        )

        foreach ($package in $packages) {
            Remove-AppxProvisionedPackage -Online `
                -PackageName $package.PackageName -ErrorAction Stop |
                Out-Null
        }
    }
}

# ------------------------------------------------------- services

$services = @()

if ($DisableTelemetryServices) {
    $services += 'DiagTrack', 'dmwappushservice'
}

if ($DisableSearchIndexer) {
    $services += 'WSearch'
}

if ($DisableSysMain) {
    $services += 'SysMain'
}

if ($DisableXboxServices) {
    $services += 'XblAuthManager', 'XblGameSave',
                 'XboxGipSvc', 'XboxNetApiSvc'
}

foreach ($svc in $services) {
    Invoke-Step "Disable service $svc" {
        $service = Get-Service -Name $svc -ErrorAction SilentlyContinue

        if (-not $service) {
            Write-Verbose "Service $svc is not present."
            return
        }

        if ($service.Status -ne 'Stopped') {
            Stop-Service -Name $svc -Force -ErrorAction Stop
        }

        Set-Service -Name $svc -StartupType Disabled -ErrorAction Stop
    }
}

# ------------------------------------------------------- scheduled tasks

$tasks = @(
    @{ Path = '\Microsoft\Windows\Autochk\'; Name = 'Proxy' }
    @{ Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'Consolidator' }
    @{ Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'UsbCeip' }
    @{ Path = '\Microsoft\Windows\DiskDiagnostic\'; Name = 'Microsoft-Windows-DiskDiagnosticDataCollector' }
)

foreach ($t in $tasks) {
    Invoke-Step "Disable task $($t.Name)" {
        $task = Get-ScheduledTask -TaskPath $t.Path `
            -TaskName $t.Name -ErrorAction SilentlyContinue

        if ($task -and $task.State -ne 'Disabled') {
            $task | Disable-ScheduledTask -ErrorAction Stop | Out-Null
        }
    }
}

# ------------------------------------------------------- legacy media player

Invoke-Step 'Disable legacy Windows Media Player feature' {
    $feature = Get-WindowsOptionalFeature -Online |
        Where-Object {
            $_.FeatureName -eq 'WindowsMediaPlayer' -and
            $_.State -eq 'Enabled'
        }

    if ($feature) {
        Disable-WindowsOptionalFeature -Online `
            -FeatureName WindowsMediaPlayer -NoRestart |
            Out-Null
    }
}

Invoke-Step 'Remove Windows Media Player capability' {
    $capabilities = @(
        Get-WindowsCapability -Online -Name '*Media.WindowsMediaPlayer*' |
            Where-Object State -eq 'Installed'
    )

    foreach ($capability in $capabilities) {
        Remove-WindowsCapability -Online `
            -Name $capability.Name -NoRestart | Out-Null
    }
}

# ------------------------------------------------------- registry tweaks

$regTweaks = @(
    @{
        Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
        Name = 'DoNotShowFeedbackNotifications'
        Value = 1
    }
    @{
        Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        Name = 'Start_TrackProgs'
        Value = 0
    }
    @{
        Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        Name = 'SystemPaneSuggestionsEnabled'
        Value = 0
    }
    @{
        Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        Name = 'SubscribedContent-338393Enabled'
        Value = 0
    }
    @{
        Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'
        Name = 'BingSearchEnabled'
        Value = 0
    }
    @{
        Path = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
        Name = 'DisableSearchBoxSuggestions'
        Value = 1
    }
)

foreach ($r in $regTweaks) {
    Invoke-Step "Registry $($r.Name)" {
        Set-RegDword -Path $r.Path -Name $r.Name -Value $r.Value
    }
}

# ------------------------------------------------------- OneDrive autostart

Invoke-Step 'Remove OneDrive autostart entry' {
    $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

    if (Test-Path $path) {
        Remove-ItemProperty -Path $path -Name OneDrive `
            -ErrorAction SilentlyContinue
    }
}

# ------------------------------------------------------- Edge background behavior

# This does NOT remove Edge. It prevents unwanted background
# execution and Startup Boost where these policies are respected.

Invoke-Step 'Disable Edge Startup Boost and background mode' {
    $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'

    Set-RegDword -Path $path -Name StartupBoostEnabled -Value 0
    Set-RegDword -Path $path -Name BackgroundModeEnabled -Value 0
}

# ------------------------------------------------------- browser installation

if ($Browser -ne 'None') {
    $packageId = $browserPackages[$Browser]

    Invoke-Step "Install $Browser ($packageId)" {
        Invoke-WinGet -Arguments @(
            'install'
            '--id', $packageId
            '--exact'
            '--source', 'winget'
            '--accept-source-agreements'
            '--accept-package-agreements'
        )
    }
}

# ------------------------------------------------------- Edge removal

if ($EdgeAction -eq 'Remove') {
    Invoke-Step 'Attempt normal Microsoft Edge uninstall' {
        Write-Host 'Using the normal WinGet uninstall mechanism.'
        Write-Host 'WebView2 Runtime will not be removed.'

        Invoke-WinGet -Arguments @(
            'uninstall'
            '--id', 'Microsoft.Edge'
            '--exact'
            '--source', 'winget'
            '--accept-source-agreements'
        )
    }
}

# ------------------------------------------------------- temp cleanup

Invoke-Step 'Clear temporary folders' {
    $tempPaths = @(
        $env:TEMP
        "$env:WINDIR\Temp"
    )

    foreach ($path in $tempPaths) {
        if (-not (Test-Path -LiteralPath $path)) {
            continue
        }

        Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop |
            ForEach-Object {
                try {
                    Remove-Item -LiteralPath $_.FullName `
                        -Recurse -Force -ErrorAction Stop
                }
                catch {
                    Write-Verbose "Skipped $($_.FullName): $($_.Exception.Message)"
                }
            }
    }
}

# ------------------------------------------------------- finish

Invoke-Step 'Restart Explorer' {
    Get-Process explorer -ErrorAction SilentlyContinue |
        Stop-Process -Force -ErrorAction SilentlyContinue

    Start-Process explorer.exe
}

# ------------------------------------------------------- report

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host '             DEBLOAT REPORT'
Write-Host '========================================' -ForegroundColor Cyan

Write-Host "Selected browser: $Browser"
Write-Host "Edge action:      $EdgeAction"
Write-Host "Failed steps:     $($failed.Count)"

if ($failed.Count -gt 0) {
    Write-Warning "The following steps failed:`n - $($failed -join "`n - ")"
}
else {
    Write-Host 'Finished with no reported failures.' -ForegroundColor Green
}

Write-Host "`nA restart is recommended." -ForegroundColor Yellow

