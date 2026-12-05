param([string]$CatalogUrl = '', [string]$DeviceId = '')
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$uri = $null
if (-not [Uri]::TryCreate($CatalogUrl, [UriKind]::Absolute, [ref]$uri) -or
    $uri.Scheme -ne 'https' -or -not $uri.Host -or $uri.UserInfo -or
    $uri.Query -or $uri.Fragment -or $uri.AbsolutePath -ne '/') {
    throw 'Usage: Run-CloudCatalog.cmd https://YOUR-ACTUAL-WORKER-HOST [Android device ID]'
}
$origin = $uri.GetLeftPart([UriPartial]::Authority)
Push-Location (Join-Path $root 'backend')
try {
    & node tools/catalog_smoke.mjs $origin
    if ($LASTEXITCODE -ne 0) { throw 'Cloud catalog smoke check failed. No app build started.' }
} finally { Pop-Location }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'Setup-Fonts.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Font setup failed. Verify network access and retry.' }
& cmd.exe /d /c Setup-Project.cmd
if ($LASTEXITCODE -ne 0) { throw 'Flutter setup failed.' }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'Enable-AndroidAudio.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Android media configuration failed.' }
$adb = Get-Command adb.exe -ErrorAction SilentlyContinue
$adbPath = if ($adb) { $adb.Source } else { $null }
if (-not $adbPath) {
    foreach ($sdk in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk")) {
        if ($sdk) {
            $candidate = Join-Path $sdk 'platform-tools\adb.exe'
            if (Test-Path -LiteralPath $candidate) { $adbPath = $candidate; break }
        }
    }
}
if (-not $adbPath) { throw 'adb.exe not found.' }
$rows = @(& $adbPath devices)
if ($LASTEXITCODE -ne 0) { throw 'adb devices failed.' }
$devices = @($rows | ForEach-Object { if ($_ -match '^(\S+)\s+device\s*$') { $Matches[1] } })
if (-not $DeviceId) {
    if ($devices.Count -ne 1) { & $adbPath devices; throw 'Connect one authorized Android device or pass its ID.' }
    $DeviceId = $devices[0]
}
if ($DeviceId -notin $devices) { throw 'Android device is not authorized/connected.' }
Write-Host "Starting release-mode Android test with HTTPS catalog: $origin"
# No adb reverse and no local HTTP flag. USB is needed only for installing/running this test.
& flutter run --release -d $DeviceId "--dart-define=GHIRAS_CATALOG_URL=$origin" --dart-define=GHIRAS_BACKGROUND_AUDIO=true
exit $LASTEXITCODE
