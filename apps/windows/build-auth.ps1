param([Parameter(Mandatory = $true)][string]$OutputDir)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath "$PSScriptRoot/../..").Path
$out = [IO.Path]::GetFullPath($OutputDir)
$version = '1.0.2365.46'
$package = "$root/.tools/webview2-$version.zip"
$hash = '1B0146D842344B8462520FB38AD8EFF46E52031C19B955376C227BEC619FAEFD'
$net = "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319"
if (!(Test-Path -LiteralPath "$net/csc.exe")) { throw 'The Windows .NET Framework x64 compiler is required.' }
[void](New-Item -ItemType Directory -Force -Path "$root/.tools", $out)
if (!(Test-Path -LiteralPath $package)) {
  Invoke-WebRequest -UseBasicParsing -Uri "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$version/microsoft.web.webview2.$version.nupkg" -OutFile $package
}
if ((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $hash) { throw 'WebView2 SDK digest mismatch.' }
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($package)
try {
  foreach ($file in @('lib/net45/Microsoft.Web.WebView2.Core.dll','lib/net45/Microsoft.Web.WebView2.WinForms.dll','runtimes/win-x64/native/WebView2Loader.dll','LICENSE.txt')) {
    $name = if ($file -eq 'LICENSE.txt') { 'WebView2-LICENSE.txt' } else { [IO.Path]::GetFileName($file) }
    $target = Join-Path $out $name
    [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry($file),$target,$true)
    if ($file.EndsWith('.dll')) {
      $sig = Get-AuthenticodeSignature -LiteralPath $target
      if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notlike 'CN=Microsoft Corporation,*') { throw 'Untrusted WebView2 component.' }
    }
  }
} finally { $archive.Dispose() }
$assemblies = @('System.Windows.Forms.dll','System.Drawing.dll',"$out/Microsoft.Web.WebView2.Core.dll","$out/Microsoft.Web.WebView2.WinForms.dll")
$refs = @($assemblies | ForEach-Object { "/reference:$($_.Replace('/','\'))" })
& "$net/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ "/win32manifest:$PSScriptRoot\app.manifest" "/out:$out\MyLifeGraph.Auth.exe" @refs "$PSScriptRoot\AuthHelper.cs"
if ($LASTEXITCODE) {throw 'Windows verification dialog build failed.'}
