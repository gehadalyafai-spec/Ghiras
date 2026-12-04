$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$path = Join-Path $root 'android\app\src\main\AndroidManifest.xml'
if (-not (Test-Path -LiteralPath $path)) { throw 'Android scaffold missing. Run Setup-Project.cmd first.' }
$ns = 'http://schemas.android.com/apk/res/android'
$serviceName = 'com.ryanheise.audioservice.AudioService'
$receiverName = 'com.ryanheise.audioservice.MediaButtonReceiver'
$activityName = 'com.ryanheise.audioservice.AudioServiceActivity'

$doc = New-Object System.Xml.XmlDocument
$doc.PreserveWhitespace = $true
$doc.Load($path)
$manifest = $doc.DocumentElement
$app = $manifest.SelectSingleNode('application')
if ($null -eq $app) { throw 'No application element in AndroidManifest.xml.' }

function Set-AndroidAttr([System.Xml.XmlElement]$element, [string]$name, [string]$value) {
    $attr = $doc.CreateAttribute('android', $name, $ns)
    $attr.Value = $value
    [void]$element.Attributes.SetNamedItem($attr)
}
function Find-Named([System.Xml.XmlElement]$parent, [string]$tag, [string]$name) {
    foreach ($child in $parent.SelectNodes($tag)) {
        if ($child.GetAttribute('name', $ns) -eq $name) { return $child }
    }
}
function Ensure-Action([System.Xml.XmlElement]$element, [string]$actionName) {
    foreach ($action in $element.SelectNodes('intent-filter/action')) {
        if ($action.GetAttribute('name', $ns) -eq $actionName) { return }
    }
    $filter = $doc.CreateElement('intent-filter')
    $action = $doc.CreateElement('action')
    Set-AndroidAttr $action 'name' $actionName
    [void]$filter.AppendChild($action)
    [void]$element.AppendChild($filter)
}

# Modify only the stock Flutter launcher. Never replace a customized activity.
$launchers = @($app.SelectNodes('activity') | Where-Object {
    $a = $_
    @($a.SelectNodes('intent-filter/category') | Where-Object { $_.GetAttribute('name', $ns) -eq 'android.intent.category.LAUNCHER' }).Count -gt 0
})
if ($launchers.Count -ne 1) { throw 'Expected exactly one launcher activity. Inspect the manifest manually.' }
$launcher = $launchers[0]
$oldName = $launcher.GetAttribute('name', $ns)
if ($oldName -ne $activityName) {
    if ($oldName -ne '.MainActivity') { throw "Custom launcher $oldName. Follow audio_service custom activity setup manually." }
    $src = Join-Path $root 'android\app\src\main'
    $activityFiles = @(Get-ChildItem -LiteralPath $src -Recurse -File | Where-Object { $_.Name -in @('MainActivity.kt','MainActivity.java') })
    if ($activityFiles.Count -ne 1) { throw 'Cannot verify stock MainActivity.' }
    $code = [IO.File]::ReadAllText($activityFiles[0].FullName)
    $stock = '^\s*package\s+[\w.]+\s*;?\s*import\s+io\.flutter\.embedding\.android\.FlutterActivity\s*;?\s*(?:class\s+MainActivity\s*:\s*FlutterActivity\s*\(\s*\)\s*(?:\{\s*\})?|public\s+class\s+MainActivity\s+extends\s+FlutterActivity\s*\{\s*\})\s*$'
    if ($code -notmatch $stock) { throw 'MainActivity is customized; no files changed. Configure its superclass manually.' }
    Set-AndroidAttr $launcher 'name' $activityName
}
foreach ($permission in @('android.permission.INTERNET','android.permission.WAKE_LOCK','android.permission.FOREGROUND_SERVICE','android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK')) {
    if ($null -eq (Find-Named $manifest 'uses-permission' $permission)) {
        $element = $doc.CreateElement('uses-permission')
        Set-AndroidAttr $element 'name' $permission
        [void]$manifest.InsertBefore($element, $app)
    }
}
$service = Find-Named $app 'service' $serviceName
if ($null -eq $service) {
    $service = $doc.CreateElement('service')
    Set-AndroidAttr $service 'name' $serviceName
    [void]$app.AppendChild($service)
}
Set-AndroidAttr $service 'foregroundServiceType' 'mediaPlayback'
Set-AndroidAttr $service 'exported' 'true'
Ensure-Action $service 'android.media.browse.MediaBrowserService'
$receiver = Find-Named $app 'receiver' $receiverName
if ($null -eq $receiver) {
    $receiver = $doc.CreateElement('receiver')
    Set-AndroidAttr $receiver 'name' $receiverName
    [void]$app.AppendChild($receiver)
}
Set-AndroidAttr $receiver 'exported' 'true'
Ensure-Action $receiver 'android.intent.action.MEDIA_BUTTON'
$backup = "$path.ghiras-backup"
if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $path -Destination $backup }
$temp = "$path.ghiras-tmp"
try {
    $doc.Save($temp)
    Move-Item -LiteralPath $temp -Destination $path -Force
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
}
Write-Host 'Android media service configured. Original manifest backup retained.'
