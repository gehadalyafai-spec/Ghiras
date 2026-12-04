$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'assets\fonts'
$revision = '8f363c2f457968a5b82a0b9f79ef333b6dcc9a23'
$files = [ordered]@{
    'OFL.txt' = '76c01b50a1da8b3ae44a6f05c2e0d6ccb1cac5b9'
    'Tajawal-Regular.ttf' = 'd23d25b8b68db86d5b727d181c2008fd874216eb'
    'Tajawal-Medium.ttf' = '96dee5410d185adfa57475bb02695c11f8836208'
    'Tajawal-Bold.ttf' = '71e1488e90215abcc8aedc541d94a2bcbec574f3'
    'Tajawal-ExtraBold.ttf' = 'e5abae9001cbfb8e9ec90e95ca669ef50bc3b138'
}
function Get-BlobHash([string]$path) {
    $result = & git hash-object --no-filters -- $path
    if ($LASTEXITCODE -ne 0) { throw "Could not hash $path" }
    return ([string]$result).Trim()
}
New-Item -ItemType Directory -Path $folder -Force | Out-Null
foreach ($name in $files.Keys) {
    $target = Join-Path $folder $name
    if ((Test-Path -LiteralPath $target) -and (Get-BlobHash $target) -eq $files[$name]) {
        Write-Host "Verified: $name"
        continue
    }
    $temp = "$target.download"
    try {
        $url = "https://raw.githubusercontent.com/google/fonts/$revision/ofl/tajawal/$name"
        Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 45 -OutFile $temp
        if ((Get-BlobHash $temp) -ne $files[$name]) { throw "Integrity check failed: $name" }
        Move-Item -LiteralPath $temp -Destination $target -Force
        Write-Host "Installed and verified: $name"
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
Write-Host 'Tajawal is ready. Rebuild Ghiras to include the offline fonts.'
