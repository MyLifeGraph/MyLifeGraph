[CmdletBinding(DefaultParameterSetName = 'Build')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Build')][string]$InputDir,
    [Parameter(Mandatory, ParameterSetName = 'Build')][string]$OutputDir,
    [Parameter(Mandatory, ParameterSetName = 'Build')][string]$Version,
    [Parameter(Mandatory, ParameterSetName = 'Test')][switch]$RunTests
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (!(Test-Path -LiteralPath $compiler)) { throw 'Windows x64 .NET Framework 4.8 is required.' }
$utf8 = [Text.UTF8Encoding]::new($false)
$setupName = 'MyLifeGraph-Windows-x64-Setup.exe'
$work = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\.tools\win-" + [Guid]::NewGuid().ToString('N').Substring(0,12))
[void][IO.Directory]::CreateDirectory($work)
$icon = "$work\app.ico"
$png = [IO.File]::ReadAllBytes("$PSScriptRoot\..\mobile\web\icons\Icon-192.png")
$writer = [IO.BinaryWriter]::new([IO.File]::Create($icon))
try {
    $writer.Write([byte[]]@(0,0,1,0,1,0,192,192,0,0,1,0,32,0))
    $writer.Write([int]$png.Length)
    $writer.Write([int]22)
    $writer.Write($png)
} finally { $writer.Dispose() }

function Get-BundleFiles([string]$Folder) {
    foreach ($item in Get-ChildItem -LiteralPath $Folder -Force) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked files cannot be bundled.' }
        if ($item.Name -match '(^\.|\.env$|\.(pem|key|pfx|p12|jks|keystore)$|^credentials\.json$|^service.account.*\.json$)') {
            throw 'Private or hidden files cannot be bundled.'
        }
        if ($item.PSIsContainer) { Get-BundleFiles $item.FullName }
        elseif ($item.Extension -notin @('.pdb','.ilk','.exp','.lib','.map','.symbols')) { $item }
    }
}

function New-WindowsInstaller([string]$Source, [string]$Destination, [string]$Number) {
    if ($Number -cnotmatch '^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$' -or
        ($Number.Split('.') | Where-Object { [int]$_ -gt 65534 })) { throw 'Use an X.Y.Z Windows version.' }
    $sourcePath = (Resolve-Path -LiteralPath $Source).Path.TrimEnd('\')
    [void](New-Item -ItemType Directory -Force -Path $Destination)
    $out = (Resolve-Path -LiteralPath $Destination).Path
    if (($out + '\').StartsWith($sourcePath + '\',[StringComparison]::OrdinalIgnoreCase)) {
        throw 'OutputDir must be outside InputDir.'
    }
    foreach ($name in @('my_life_graph.exe','flutter_windows.dll','data\app.so','data\icudtl.dat')) {
        if (![IO.File]::Exists("$sourcePath\$name")) { throw "Missing Flutter release file $name." }
    }
    if (![IO.Directory]::Exists("$sourcePath\data\flutter_assets")) { throw 'Missing Flutter assets.' }
    if (!$RunTests) {
        foreach ($name in @('MyLifeGraph.Auth.exe','MyLifeGraph.Blocking.exe','WebView2Loader.dll',
            'Microsoft.Web.WebView2.Core.dll','Microsoft.Web.WebView2.WinForms.dll',
            'WebView2-LICENSE.txt','flutter_secure_storage_windows_plugin.dll','url_launcher_windows_plugin.dll',
            'data\windows-client.json','data\flutter_assets\AssetManifest.bin')) {
            if (![IO.File]::Exists("$sourcePath\$name")) { throw "Missing desktop component $name." }
        }
        $config = Get-Content -LiteralPath "$sourcePath\data\windows-client.json" -Raw | ConvertFrom-Json
        $expected = (git -C "$PSScriptRoot\..\.." rev-parse HEAD).Trim()
        if ($config.APP_RELEASE_TAG -cne "windows-v$Number" -or $config.APP_BUILD_SHA -cne $expected) {
            throw 'Windows client identity does not match the signing target.'
        }
    }

    $build = "$work\Build.cs"
    $testRoot = if ($RunTests) { 'internal const string TestRoot = @"' + $work + '\Installed";' } else { '' }
    $key = $signer.ToXmlString($false)
    [IO.File]::WriteAllText($build, @"
using System.Reflection;
[assembly: AssemblyTitle("MyLifeGraph for Windows")]
[assembly: AssemblyProduct("MyLifeGraph")]
[assembly: AssemblyVersion("$Number.0")]
namespace MyLifeGraph.Windows {
    internal static class Build {
        internal const string Number = "$Number";
        internal const string PublicKey = "$key";
        $testRoot
    }
}
"@, $utf8)
    $common = @('/nologo','/platform:x64','/optimize+',"/win32manifest:$PSScriptRoot\app.manifest",
        "/win32icon:$icon",'/reference:System.Windows.Forms.dll','/reference:System.Web.Extensions.dll',
        '/reference:System.IO.Compression.dll',"$PSScriptRoot\Installer.cs",$build)
    if ($RunTests) { $common += '/define:INSTALLER_TEST' }
    $updater = @("$PSScriptRoot\Update.cs")
    if ($RunTests) { $updater += "$PSScriptRoot\InstallerTests.cs" }
    $launcher = "$work\MyLifeGraph.exe"
    & $compiler /target:winexe /main:MyLifeGraph.Windows.Update "/out:$launcher" @common @updater
    if ($LASTEXITCODE) { throw 'Windows launcher build failed.' }

    $files = [ordered]@{'MyLifeGraph.exe' = $launcher}
    foreach ($file in Get-BundleFiles $sourcePath) {
        $path = $file.FullName.Substring($sourcePath.Length + 1).Replace('\','/')
        if (!$path.Contains('/') -and $path -notmatch '^(my_life_graph\.exe|MyLifeGraph\.(Auth|Blocking)\.exe|[^/]+\.dll|(WebView2-)?LICENSE(\.txt)?)$') {
            throw "Unexpected top-level Flutter release file $path."
        }
        $files.Add($path, $file.FullName)
    }
    $payload = "$work\app.zip"
    $zip = [IO.Compression.ZipArchive]::new([IO.File]::Create($payload),[IO.Compression.ZipArchiveMode]::Create)
    try {
        $rows = [Collections.Generic.List[string]]::new()
        $rows.Add("MyLifeGraph-Windows-x64 windows-v$Number")
        foreach ($file in $files.GetEnumerator()) {
            $hash = (Get-FileHash -LiteralPath $file.Value -Algorithm SHA256).Hash
            $rows.Add($hash + [char]9 + $file.Key)
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.Value, $file.Key)
        }
        $manifest = $utf8.GetBytes([string]::Join([char]10,$rows.ToArray()))
        $entries = @{'windows-files.txt' = $manifest; 'windows-files.sig' = $signer.SignData($manifest,'SHA256')}
        foreach ($entry in $entries.GetEnumerator()) {
            $stream = $zip.CreateEntry($entry.Key).Open()
            try { $stream.Write($entry.Value, 0, $entry.Value.Length) } finally { $stream.Dispose() }
        }
    } finally { $zip.Dispose() }

    $setup = "$out\$setupName"
    & $compiler /target:winexe "/out:$setup" "/resource:$payload,Windows.zip" @common "$PSScriptRoot\Setup.cs"
    if ($LASTEXITCODE) { throw 'Windows installer build failed.' }
    $hash = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash
    $message = [Text.Encoding]::ASCII.GetBytes("$setupName windows-v$Number" + [char]10 + $hash + [char]10)
    [IO.File]::WriteAllBytes("$setup.sig", $signer.SignData($message,'SHA256'))
    $sigHash = (Get-FileHash -LiteralPath "$setup.sig" -Algorithm SHA256).Hash
    [IO.File]::WriteAllLines("$out\SHA256SUMS", @("$hash  $setupName","$sigHash  $setupName.sig"), $utf8)
    Write-Output $setup
}

# Use a dedicated, current-user, non-exportable RSA signing identity. Only
# the first Windows release may initialize it. Losing it requires a manual
# trust migration. The offline test suite uses a disposable, unpersisted key.
$csp = [Security.Cryptography.CspParameters]::new(24)
if ($RunTests) {
    $csp.Flags = [Security.Cryptography.CspProviderFlags]::CreateEphemeralKey
} else {
    $csp.KeyContainerName = 'MyLifeGraph.Windows.Release.v1'
    if ($Version -eq '0.1.0') {
        $csp.Flags = [Security.Cryptography.CspProviderFlags]::UseNonExportableKey
    } else {
        $csp.Flags = [Security.Cryptography.CspProviderFlags]::UseExistingKey
    }
}
$signer = [Security.Cryptography.RSACryptoServiceProvider]::new(3072, $csp)
try {
    if (!$RunTests -and ($signer.KeySize -ne 3072 -or $signer.CspKeyContainerInfo.Exportable)) {
        throw 'Unexpected Windows release key configuration.'
    }
    if ($RunTests) {
        $fixture = "$work\Fixture"
        [void][IO.Directory]::CreateDirectory("$fixture\data\flutter_assets\assets")
        & $compiler /nologo /target:winexe /platform:x64 "/out:$fixture\my_life_graph.exe" /define:STUB "$PSScriptRoot\InstallerTests.cs"
        if ($LASTEXITCODE) { throw 'Test Flutter stub build failed.' }
        foreach ($file in @('flutter_windows.dll','MyLifeGraph.Blocking.exe','MyLifeGraph.Auth.exe','WebView2-LICENSE.txt','data\app.so','data\icudtl.dat','data\flutter_assets\assets\test.bin')) {
            [IO.File]::WriteAllText("$fixture\$file", 'test')
        }
        foreach ($number in @('0.1.0','0.1.1')) { New-WindowsInstaller $fixture "$work\$number" $number }
        # Also compile the real network and shell branches without running them.
        & $compiler /nologo /target:library /platform:x64 "/out:$work\Production.dll" /reference:System.IO.Compression.dll /reference:System.Web.Extensions.dll /reference:System.Windows.Forms.dll "$PSScriptRoot\Installer.cs" "$PSScriptRoot\Setup.cs" "$PSScriptRoot\Update.cs" "$work\Build.cs"
        if ($LASTEXITCODE) { throw 'Production installer source check failed.' }
        & $compiler /nologo /target:exe /platform:x64 /define:INSTALLER_TEST /main:MyLifeGraph.Windows.InstallerTests "/out:$work\InstallerTests.exe" /reference:System.Web.Extensions.dll /reference:System.Windows.Forms.dll "$PSScriptRoot\Installer.cs" "$PSScriptRoot\InstallerTests.cs" "$PSScriptRoot\Update.cs" "$work\Build.cs"
        if ($LASTEXITCODE) { throw 'Installer test build failed.' }
        & "$work\InstallerTests.exe"
        if ($LASTEXITCODE) { throw 'Installer tests failed.' }
    } else {
        New-WindowsInstaller $InputDir $OutputDir $Version
    }
} finally {
    $signer.Dispose()
    foreach ($file in @('app.ico','Build.cs','MyLifeGraph.exe','app.zip')) { [IO.File]::Delete("$work\$file") }
    if (![IO.Directory]::EnumerateFileSystemEntries($work).GetEnumerator().MoveNext()) { [IO.Directory]::Delete($work, $false) }
}
