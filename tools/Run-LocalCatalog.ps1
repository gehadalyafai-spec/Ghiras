param([string]$DeviceId = '')
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
try {
    $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8787/v1/health' -TimeoutSec 5
    if ($health.ok -ne $true) { throw 'Unexpected response' }
} catch { throw 'Start Ghiras backend in another terminal (cd backend; npm run dev) first.' }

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
if (-not $adbPath) { throw 'adb.exe not found. Set ANDROID_HOME or add platform-tools to PATH.' }
$rows = @(& $adbPath devices)
if ($LASTEXITCODE -ne 0) { throw 'adb devices failed' }
$devices = @($rows | ForEach-Object { if ($_ -match '^(\S+)\s+device\s*$') { $Matches[1] } })
if (-not $DeviceId) {
    if ($devices.Count -ne 1) { & $adbPath devices; throw 'Connect one authorized Android device, or pass its ID to Run-LocalCatalog.cmd.' }
    $DeviceId = $devices[0]
}
if ($DeviceId -notin $devices) { throw 'Selected Android device is not authorized/connected.' }

# Debug-only Android network configuration. Do not alter release policy.
$debug = Join-Path $root 'android\app\src\debug'
$manifestPath = Join-Path $debug 'AndroidManifest.xml'
$mainPath = Join-Path $root 'android\app\src\main\AndroidManifest.xml'
$ns = 'http://schemas.android.com/apk/res/android'
$configRef = '@xml/ghiras_debug_network'
$doc = New-Object System.Xml.XmlDocument
$doc.PreserveWhitespace = $true
$doc.Load($manifestPath)
$main = New-Object System.Xml.XmlDocument
$main.Load($mainPath)
$mainApp = $main.DocumentElement.SelectSingleNode('application')
if ($null -ne $mainApp -and $mainApp.GetAttribute('networkSecurityConfig',$ns)) { throw 'Existing main network security config; review manually.' }
$app = $doc.DocumentElement.SelectSingleNode('application')
if ($null -eq $app) { $app = $doc.CreateElement('application'); [void]$doc.DocumentElement.AppendChild($app) }
$existing = $app.GetAttribute('networkSecurityConfig',$ns)
if ($existing -and $existing -ne $configRef) { throw 'Existing custom debug network security config; review manually.' }
if ($app.GetAttribute('usesCleartextTraffic',$ns)) { throw 'Existing debug cleartext policy; review manually.' }
function Set-Attr([System.Xml.XmlElement]$element,[string]$name,[string]$value) {
    $attr = $doc.CreateAttribute('android',$name,$ns)
    $attr.Value=$value
    [void]$element.Attributes.SetNamedItem($attr)
}
Set-Attr $app 'networkSecurityConfig' $configRef
$policy = @($app.SelectNodes('meta-data') | Where-Object { $_.GetAttribute('name',$ns) -eq 'io.flutter.network-policy' })
if ($policy.Count -gt 1) { throw 'Duplicate Flutter debug network policy' }
if ($policy.Count -eq 1) {
    if ($policy[0].GetAttribute('resource',$ns) -ne $configRef) { throw 'Existing custom Flutter debug network policy' }
} else {
    $meta=$doc.CreateElement('meta-data')
    Set-Attr $meta 'name' 'io.flutter.network-policy'
    Set-Attr $meta 'resource' $configRef
    [void]$app.AppendChild($meta)
}
$xmlDir=Join-Path $debug 'res\xml'
New-Item -ItemType Directory -Path $xmlDir -Force | Out-Null
$config=Join-Path $xmlDir 'ghiras_debug_network.xml'
$content=@'
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false" />
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="false">127.0.0.1</domain>
        <domain includeSubdomains="false">localhost</domain>
    </domain-config>
</network-security-config>
'@
if ((Test-Path -LiteralPath $config) -and ([IO.File]::ReadAllText($config).Trim() -ne $content.Trim())) { throw 'Existing custom ghiras_debug_network.xml; review manually.' }
[IO.File]::WriteAllText($config,$content,(New-Object System.Text.UTF8Encoding($false)))
$backup="$manifestPath.ghiras-local-backup"
if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $manifestPath -Destination $backup }
$doc.Save($manifestPath)
& $adbPath -s $DeviceId reverse tcp:8787 tcp:8787
if ($LASTEXITCODE -ne 0) { throw 'adb reverse failed' }
Write-Host "Starting debug build on $DeviceId using USB loopback."
# Keep the mapping for the installed debug app after flutter run exits.
# Android removes it on disconnect; rerun this script or adb reverse to reconnect.
& flutter run --debug -d $DeviceId --dart-define=GHIRAS_LOCAL_CATALOG=true --dart-define=GHIRAS_CATALOG_URL=http://127.0.0.1:8787 --dart-define=GHIRAS_BACKGROUND_AUDIO=true
exit $LASTEXITCODE
