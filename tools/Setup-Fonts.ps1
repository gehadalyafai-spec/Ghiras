$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'assets\fonts'
$revision = '8f363c2f457968a5b82a0b9f79ef333b6dcc9a23'
$files = [ordered]@{
    'OFL.txt' = @('tajawal/OFL.txt', '76c01b50a1da8b3ae44a6f05c2e0d6ccb1cac5b9')
    'Tajawal-Regular.ttf' = @('tajawal/Tajawal-Regular.ttf', 'd23d25b8b68db86d5b727d181c2008fd874216eb')
    'Tajawal-Medium.ttf' = @('tajawal/Tajawal-Medium.ttf', '96dee5410d185adfa57475bb02695c11f8836208')
    'Tajawal-Bold.ttf' = @('tajawal/Tajawal-Bold.ttf', '71e1488e90215abcc8aedc541d94a2bcbec574f3')
    'Tajawal-ExtraBold.ttf' = @('tajawal/Tajawal-ExtraBold.ttf', 'e5abae9001cbfb8e9ec90e95ca669ef50bc3b138')
    'Cairo-OFL.txt' = @('cairo/OFL.txt', 'f6e87d489b3f459dde4e0f457fdd63e1f39bfe67')
    'Cairo-Variable.ttf' = @('cairo/Cairo%5Bslnt%2Cwght%5D.ttf', '25641b1c828857698457bcd9f5a102616b4e8033')
    'Amiri-OFL.txt' = @('amiri/OFL.txt', 'a6051797e5f1910347b586dc06d4c1130f00da28')
    'Amiri-Regular.ttf' = @('amiri/Amiri-Regular.ttf', '14dfa0d6c80db50460d23daa306a7ac92e74676f')
    'Amiri-Bold.ttf' = @('amiri/Amiri-Bold.ttf', '017afa9adb8ce417b08796d22d9204569ad211c7')
    'Plex-OFL.txt' = @('ibmplexsansarabic/OFL.txt', 'c35c4c618fab33da8695177b3a6cefe0810b7b28')
    'IBMPlexSansArabic-Regular.ttf' = @('ibmplexsansarabic/IBMPlexSansArabic-Regular.ttf', 'e779068718b9801b809605b2bf3067121cce524c')
    'IBMPlexSansArabic-Medium.ttf' = @('ibmplexsansarabic/IBMPlexSansArabic-Medium.ttf', 'e82313893b5b5b6af3e7429f5b798666f1e0b097')
    'IBMPlexSansArabic-Bold.ttf' = @('ibmplexsansarabic/IBMPlexSansArabic-Bold.ttf', '211ff62d8d1778bff69a1b3a906b2ad1686564bc')
    'Alexandria-OFL.txt' = @('alexandria/OFL.txt', 'bf71099c5ad317e98b0502cfb92eb3e8401d5bd6')
    'Alexandria-Variable.ttf' = @('alexandria/Alexandria%5Bwght%5D.ttf', '2c6c226dc74899321d4939f32d55f6acb97a59b2')
}
function Get-BlobHash([string]$path) {
    $result = & git hash-object --no-filters -- $path
    if ($LASTEXITCODE -ne 0) { throw "Could not hash $path" }
    return ([string]$result).Trim()
}
New-Item -ItemType Directory -Path $folder -Force | Out-Null
foreach ($name in $files.Keys) {
    $target = Join-Path $folder $name
    if ((Test-Path -LiteralPath $target) -and (Get-BlobHash $target) -eq $files[$name][1]) {
        Write-Host "Verified: $name"
        continue
    }
    $temp = "$target.download"
    try {
        $url = "https://raw.githubusercontent.com/google/fonts/$revision/ofl/$($files[$name][0])"
        Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 45 -OutFile $temp
        if ((Get-BlobHash $temp) -ne $files[$name][1]) { throw "Integrity check failed: $name" }
        Move-Item -LiteralPath $temp -Destination $target -Force
        Write-Host "Installed and verified: $name"
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
Write-Host 'Five Arabic font families are ready. Rebuild Ghiras to include the offline fonts.'
