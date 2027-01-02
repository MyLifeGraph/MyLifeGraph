param([switch]$SkipFlutter)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$mobile = "$root/apps/mobile"
$out = [IO.Path]::GetFullPath("$mobile/build/windows-local")
$version = '1.0.2365.46'
$package = "$root/.tools/webview2-$version.zip"
$hash = '1B0146D842344B8462520FB38AD8EFF46E52031C19B955376C227BEC619FAEFD'
$net = "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319"
if (!(Test-Path "$net/csc.exe")) { throw 'The Windows .NET Framework x64 compiler is required.' }
[void](New-Item -ItemType Directory -Force -Path "$root/.tools", $out)
if (!(Test-Path -LiteralPath $package)) {
  Invoke-WebRequest -UseBasicParsing -Uri "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$version/microsoft.web.webview2.$version.nupkg" -OutFile $package
}
if ((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $hash) { throw 'WebView2 SDK digest mismatch.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($package)
try {
  foreach ($file in @('lib/net45/Microsoft.Web.WebView2.Core.dll','lib/net45/Microsoft.Web.WebView2.WinForms.dll','runtimes/win-x64/native/WebView2Loader.dll','LICENSE.txt')) {
    $target = Join-Path $out ([IO.Path]::GetFileName($file))
    [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry($file),$target,$true)
    if ($file.EndsWith('.dll')) {
      $sig = Get-AuthenticodeSignature -LiteralPath $target
      if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notlike 'CN=Microsoft Corporation,*') { throw 'Untrusted WebView2 component.' }
    }
  }
} finally { $archive.Dispose() }
if (!$SkipFlutter) {
  Push-Location $mobile
  try {
    flutter build web --release --no-pub --no-web-resources-cdn --dart-define=USE_MOCK_DATA=true --dart-define=MYLIFEGRAPH_WINDOWS=true --output=build/windows-local/ui
    if ($LASTEXITCODE) {throw 'Flutter Windows bundle failed.'}
  } finally {Pop-Location}
}
if (!(Test-Path "$out/ui/main.dart.js")) { throw 'Missing Flutter bundle.' }
$assemblies = @('System.Windows.Forms.dll','System.Drawing.dll','System.Web.Extensions.dll',"$net/WPF/UIAutomationClient.dll","$net/WPF/UIAutomationTypes.dll","$net/WPF/WindowsBase.dll","$out/Microsoft.Web.WebView2.Core.dll","$out/Microsoft.Web.WebView2.WinForms.dll")
$refs = @($assemblies | ForEach-Object { "/reference:$($_.Replace('/','\'))" })
$src = (Resolve-Path "$root/apps/windows").Path
& "$net/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ "/win32manifest:$src\app.manifest" "/out:$out\MyLifeGraph.exe" @refs "$src\Program.cs" "$src\Blocking.cs"
if ($LASTEXITCODE) {throw 'Windows host build failed.'}
$tests = "$mobile/build/WindowsBlockingTests.exe"
& "$net/csc.exe" /nologo /target:exe /platform:x64 "/out:$tests" @refs "$src\Blocking.cs" "$src\BlockingTests.cs"
if ($LASTEXITCODE) {throw 'Windows test build failed.'}
& $tests "$mobile/build"
if ($LASTEXITCODE) {throw 'Windows guard checks failed.'}
Write-Output "$out/MyLifeGraph.exe"
