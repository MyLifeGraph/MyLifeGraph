param([Parameter(Mandatory = $true)][string]$OutputDir)
$ErrorActionPreference = 'Stop'
$net = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$compiler = "$net\csc.exe"
if (!(Test-Path -LiteralPath $compiler)) { throw 'The Windows .NET Framework x64 compiler is required.' }

$testDir = [IO.Path]::GetFullPath("$PSScriptRoot\..\mobile\build\windows-blocking-tests")
[void](New-Item -ItemType Directory -Force -Path $OutputDir, $testDir)
$helper = Join-Path (Resolve-Path -LiteralPath $OutputDir).Path 'MyLifeGraph.Blocking.exe'
$tests = Join-Path $testDir 'WindowsBlockingTests.exe'
$assemblies = @(
  'System.Windows.Forms.dll', 'System.Drawing.dll', 'System.Web.Extensions.dll',
  "$net\WPF\UIAutomationClient.dll", "$net\WPF\UIAutomationTypes.dll", "$net\WPF\WindowsBase.dll"
)
$refs = @($assemblies | ForEach-Object { "/reference:$_" })
$sources = @("$PSScriptRoot\Blocking.cs", "$PSScriptRoot\BlockingHost.cs")
& $compiler /nologo /target:winexe /platform:x64 /optimize+ "/win32manifest:$PSScriptRoot\app.manifest" "/out:$helper" @refs @sources
if ($LASTEXITCODE) { throw 'Windows blocking helper build failed.' }
& $compiler /nologo /target:exe /platform:x64 /main:MyLifeGraph.BlockingTests "/out:$tests" @refs @sources "$PSScriptRoot\BlockingTests.cs"
if ($LASTEXITCODE) { throw 'Windows blocking test build failed.' }
& $tests $testDir $helper
if ($LASTEXITCODE) { throw 'Windows blocking checks failed.' }
