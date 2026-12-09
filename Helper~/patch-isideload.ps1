$ErrorActionPreference = 'Stop'
$cacheRoot = Join-Path $env:USERPROFILE '.cargo\git\checkouts'
if (-not (Test-Path $cacheRoot)) { throw "Cargo cache not found. Run cargo fetch --locked first." }
$matches = @(Get-ChildItem -Path $cacheRoot -Directory -Filter 'isideload-*' | ForEach-Object {
    Get-ChildItem -Path $_.FullName -Directory | ForEach-Object {
        $candidate = Join-Path $_.FullName 'isideload\src\anisette\remote_v3\mod.rs'
        if (Test-Path $candidate) { Get-Item $candidate }
    }
})
if ($matches.Count -ne 1) { throw "Expected one pinned isideload file, found $($matches.Count)." }
$file = $matches[0].FullName
$content = [System.IO.File]::ReadAllText($file)
function Replace-Exact([string]$Text, [string]$Old, [string]$New, [int]$ExpectedCount, [string]$Label) {
    $count = ([regex]::Matches($Text, [regex]::Escape($Old))).Count
    if ($count -ne $ExpectedCount) { throw "Patch check failed for '$Label': expected $ExpectedCount, found $count in $file." }
    return $Text.Replace($Old, $New)
}
$content = Replace-Exact $content '<Mac15,7> <macOS;27.0;26A5378j> <com.apple.AuthKit/1 (com.apple.akd/1.0)>' '<MacBookPro17,1> <Mac OS X;27.2.1;26B131> <com.apple.AuthKit/1 (com.apple.akd/1.0)>' 1 'GrandSlam client info'
$content = Replace-Exact $content 'akd/1.0 CFNetwork/808.1.4' 'akd/1.0 CFNetwork/3896.200.61 Darwin/27.2.0' 1 'GrandSlam User-Agent'
$content = Replace-Exact $content '"anisette_state"' '"anisette_state_v2"' 2 'Anisette state key reset'
[System.IO.File]::WriteAllText($file, $content, [System.Text.UTF8Encoding]::new($false))
Write-Host "Patched pinned isideload source: $file"
