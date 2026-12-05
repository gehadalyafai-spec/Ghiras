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
# Preserve dynamically resolved notification resources in release builds.
$res = Join-Path $root 'android\app\src\main\res'
$iconDir = Join-Path $res 'drawable'
$keepDir = Join-Path $res 'raw'
$iconPath = Join-Path $iconDir 'ghiras_media_notification.xml'
$keepPath = Join-Path $keepDir 'ghiras_media_keep.xml'
$legacyKeepPath = Join-Path $keepDir 'org.ghiras.media.keep.xml'
$icon = @'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF"
        android:pathData="M12,2 L8.5,7 L12,10.5 L15.5,7 Z M2,10 C2,17 6,21 12,22 C18,21 22,17 22,10 C17,10 14,13 12,17 C10,13 7,10 2,10 Z"/>
</vector>
'@
$keep = @'
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ghiras_media_notification,@drawable/audio_service_*" />
'@
# Migrate the old generated filename, which Android's resource merger rejects.
# Never delete a customized legacy file or unrelated resource.
$hasLegacyKeep = Test-Path -LiteralPath $legacyKeepPath
if ($hasLegacyKeep) {
    $legacyContent = [IO.File]::ReadAllText($legacyKeepPath)
    if (($legacyContent.Trim() -replace '\r','') -ne ($keep.Trim() -replace '\r','')) {
        throw "Customized legacy resource $legacyKeepPath. Move it outside res and review it manually."
    }
}
# Refuse to overwrite customized resources.
$mediaResources = @(@{Path=$iconPath;Content=$icon}, @{Path=$keepPath;Content=$keep})
foreach ($resource in $mediaResources) {
    if (Test-Path -LiteralPath $resource.Path) {
        $existing = [IO.File]::ReadAllText($resource.Path)
        if (($existing.Trim() -replace '\r','') -ne ($resource.Content.Trim() -replace '\r','')) {
            throw "Customized media resource $($resource.Path). Review manually."
        }
    }
}
foreach ($dir in @($iconDir,$keepDir)) {
    [void](New-Item -ItemType Directory -Path $dir -Force)
}
foreach ($resource in $mediaResources) {
    if (-not (Test-Path -LiteralPath $resource.Path)) {
        [IO.File]::WriteAllText($resource.Path, $resource.Content, [System.Text.UTF8Encoding]::new($false))
    }
}

# Only remove the known generated legacy file after the valid replacement exists.
if ($hasLegacyKeep) {
    Remove-Item -LiteralPath $legacyKeepPath
    Write-Host 'Migrated legacy media keep resource to ghiras_media_keep.xml.'
}

$backup = "$path.ghiras-backup"
if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $path -Destination $backup }
$temp = "$path.ghiras-tmp"
try {
    $doc.Save($temp)
    Move-Item -LiteralPath $temp -Destination $path -Force
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
}
Write-Host 'Android media service and release notification resources configured. Original manifest backup retained.'
