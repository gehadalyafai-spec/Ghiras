# Check for the known legacy C++/WinRT SDK problem before invoking CMake.
$roots = @()
foreach ($key in @('HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows Kits\Installed Roots')) {
    $value = (Get-ItemProperty -LiteralPath $key -Name KitsRoot10 -ErrorAction SilentlyContinue).KitsRoot10
    if ($value) { $roots += $value }
}
if (${env:ProgramFiles(x86)}) {
    $roots += (Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10')
}
$sdks = @(foreach ($root in ($roots | Select-Object -Unique)) {
    $include = Join-Path $root 'Include'
    foreach ($dir in (Get-ChildItem -LiteralPath $include -Directory -ErrorAction SilentlyContinue)) {
        $version = $null
        if ([version]::TryParse($dir.Name, [ref]$version) -and (Test-Path (Join-Path $dir.FullName 'cppwinrt\winrt\base.h'))) {
            $version
        }
    }
})
$sdks = @($sdks | Sort-Object -Unique -Descending)
if ($sdks.Count -eq 0) {
    Write-Warning 'No C++/WinRT SDK headers detected. Check flutter doctor -v and Visual Studio Installer.'
    exit 0
}
Write-Host ('Detected Windows SDKs: ' + ($sdks -join ', '))
if ($sdks[0] -le [version]'10.0.18362.0') {
    Write-Host 'Legacy Windows SDK detected. C++/WinRT may fail with C5205/C2220.' -ForegroundColor Red
    Write-Host 'Install Windows 11 SDK 10.0.26100.0 (or 10.0.22621.0) in Visual Studio Installer.'
    Write-Host 'Then run flutter clean and Run-Desktop.cmd again.'
    Write-Host 'Guide: https://learn.microsoft.com/en-us/windows/apps/windows-sdk/downloads'
    exit 1
}
foreach ($cache in (Get-ChildItem -Path (Join-Path $PSScriptRoot '..\build\windows') -Filter CMakeCache.txt -Recurse -File -ErrorAction SilentlyContinue)) {
    if (Select-String -LiteralPath $cache.FullName -Pattern '^CMAKE_VS_WINDOWS_TARGET_PLATFORM_VERSION:[^=]+=10\.0\.18362\.0\s*$' -Quiet) {
        Write-Warning 'CMake cache still targets Windows SDK 18362. Run flutter clean before rebuilding.'
    }
}
exit 0
