$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'branding\android'
$android = Join-Path $root 'android\app\src\main'
$manifestPath = Join-Path $android 'AndroidManifest.xml'
if (-not (Test-Path -LiteralPath $manifestPath)) { throw 'Android scaffold missing. Run Setup-Project.cmd.' }
$ns = 'http://schemas.android.com/apk/res/android'
$doc = New-Object System.Xml.XmlDocument
$doc.PreserveWhitespace = $true
$doc.Load($manifestPath)
$app = $doc.DocumentElement.SelectSingleNode('application')
if ($null -eq $app) { throw 'Missing application element in Android manifest.' }
$files = @(
    'drawable\ghiras_launcher_foreground.xml',
    'values\ghiras_launcher_colors.xml',
    'mipmap-anydpi\ghiras_launcher.xml',
    'mipmap-anydpi-v26\ghiras_launcher.xml',
    'mipmap-anydpi-v33\ghiras_launcher.xml'
)
foreach ($relative in $files) {
    $from = Join-Path $source $relative
    $to = Join-Path (Join-Path $android 'res') $relative
    if (-not (Test-Path -LiteralPath $from)) { throw "Missing launcher source: $from" }
    $xml = New-Object System.Xml.XmlDocument
    $xml.Load($from)
    if (Test-Path -LiteralPath $to) {
        if ((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash) {
            throw "Existing customized Ghiras launcher resource: $to. Review manually."
        }
    }
}
foreach ($relative in $files) {
    $from = Join-Path $source $relative
    $to = Join-Path (Join-Path $android 'res') $relative
    [void](New-Item -ItemType Directory -Path (Split-Path -Parent $to) -Force)
    if (-not (Test-Path -LiteralPath $to)) { Copy-Item -LiteralPath $from -Destination $to }
}
$changed = $false
# Use code points so Windows PowerShell 5.1 reads the script safely without a BOM.
$displayName = -join ([char[]]@(0x063A,0x0631,0x0627,0x0633))
if ($app.GetAttribute('label',$ns) -ne $displayName) {
    $attr = $doc.CreateAttribute('android','label',$ns)
    $attr.Value = $displayName
    [void]$app.Attributes.SetNamedItem($attr)
    $changed = $true
}
foreach ($name in @('icon','roundIcon')) {
    if ($app.GetAttribute($name,$ns) -ne '@mipmap/ghiras_launcher') {
        $attr = $doc.CreateAttribute('android',$name,$ns)
        $attr.Value = '@mipmap/ghiras_launcher'
        [void]$app.Attributes.SetNamedItem($attr)
        $changed = $true
    }
}
if ($changed) {
    $backup = "$manifestPath.ghiras-launcher-backup"
    if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $manifestPath -Destination $backup }
    $temp = "$manifestPath.ghiras-launcher-tmp"
    try {
        $doc.Save($temp)
        Move-Item -LiteralPath $temp -Destination $manifestPath -Force
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
Write-Host 'Ghiras launcher configured (Arabic display name, legacy, adaptive and themed Android icons).'
