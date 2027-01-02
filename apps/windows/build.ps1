param(
    [Parameter(Mandatory)][string]$RunnerDir,
    [Parameter(Mandatory)][string]$OutputDir,
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$mobile = "$root\apps\mobile"
$runner = (Resolve-Path -LiteralPath $RunnerDir).Path
$out = [IO.Path]::GetFullPath($OutputDir)
if (Test-Path -LiteralPath $out) { throw 'Use a fresh output directory.' }
$sha = (git -C $root rev-parse HEAD).Trim()
$source = (Get-Content -LiteralPath "$runner\runner-revision.txt" -Raw).Trim()
if ($source -cnotmatch '^[0-9a-f]{40}$') { throw 'Missing runner source identity.' }
git -C $root merge-base --is-ancestor $source $sha
if ($LASTEXITCODE) { throw 'Unrelated Windows runner source.' }
git -C $root diff --quiet $source -- apps/mobile/windows apps/mobile/pubspec.yaml apps/mobile/pubspec.lock .github/workflows/windows-engine.yml
if ($LASTEXITCODE) { throw 'Runner or plugin source changed. Rebuild the Windows runner.' }
$versionInfo = flutter --version --machine | ConvertFrom-Json
$revision = (Get-Content -LiteralPath "$runner\flutter-revision.txt" -Raw).Trim()
if ($revision -cne $versionInfo.frameworkRevision) { throw 'Flutter SDK does not match the Windows runner.' }

# SDK assemble accepts encoded project defines. The public environment is
# separately validated and signed, so no client key appears in process arguments.
Push-Location $mobile
try {
    $defines = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('MYLIFEGRAPH_WINDOWS=true'))
    flutter assemble --no-version-check --output=build/windows-aot '-dTargetPlatform=windows-x64' '-dTrackWidgetCreation=false' '-dBuildMode=release' '-dTargetFile=lib/main_windows.dart' '-dTreeShakeIcons=true' '-dDartObfuscation=false' "-dDartDefines=$defines" release_bundle_windows-x64_assets
    if ($LASTEXITCODE) { throw 'Flutter Windows AOT build failed.' }
} finally { Pop-Location }

[void][IO.Directory]::CreateDirectory("$out\data")
Copy-Item -LiteralPath "$runner\my_life_graph.exe" -Destination $out
Get-ChildItem -LiteralPath $runner -Filter '*.dll' -File | Copy-Item -Destination $out
Copy-Item -LiteralPath "$runner\data\icudtl.dat","$mobile\build\windows-aot\windows\app.so" -Destination "$out\data"
Copy-Item -LiteralPath "$mobile\build\windows-aot\flutter_assets" -Destination "$out\data" -Recurse
foreach ($helper in @('auth','blocking')) {
    powershell.exe -NoProfile -File "$PSScriptRoot\build-$helper.ps1" -OutputDir $out
    if ($LASTEXITCODE) { throw "Windows $helper helper build failed." }
}

# Apply the shared hosted checks, then label this bundle with the Windows tag.
# Only allowlisted public client settings reach the signed installation.
$env:APP_BUILD_SHA = $sha
$env:WINDOWS_BUILD_VERSION = $Version
$env:WINDOWS_CLIENT_OUTPUT = "$out\data\windows-client.json"
node "$PSScriptRoot\write-client.mjs"
if ($LASTEXITCODE) { throw 'Public Windows configuration could not be validated.' }
Write-Host "Prepared Windows $Version ($sha). Test before signing."
