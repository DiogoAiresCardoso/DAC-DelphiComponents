# Delphi 10.2 Tokyo Win32. Compila somente pacotes oficiais e demo/Demo.dproj.
[CmdletBinding()]
param(
    [ValidateSet('Debug','Release')]
    [string[]]$Config = @('Debug','Release'),
    [string]$BdsRoot = 'C:\Program Files (x86)\Embarcadero\Studio\19.0',
    [string]$SkiaRoot = $env:SKIADIR,
    [ValidateSet('Debug','Release')]
    [string]$SkiaLibrary = 'Debug',
    [switch]$Validar,
    [switch]$ValidarUIA,
    [switch]$Capturar
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $SkiaRoot) { $SkiaRoot = Join-Path $root '..\Skia4Delphi' }
$SkiaRoot = (Resolve-Path -LiteralPath $SkiaRoot).Path
$skia = Join-Path $SkiaRoot "Library\RAD Studio 10.2 Tokyo\Win32\$SkiaLibrary"
$lib = Join-Path $BdsRoot 'lib\Win32\release'
$compiler = Join-Path $BdsRoot 'bin\dcc32.exe'
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v3.5'
$msbuild = Join-Path $framework 'MSBuild.exe'
$logs = Join-Path $root 'Build\Provenance'
$targets = @($compiler, $msbuild, "$SkiaRoot\Binary\Shared\Win32\sk4d.dll",
    "$skia\Skia.Package.RTL.dcp", "$skia\Skia.Package.VCL.dcp")
foreach ($target in $targets) {
    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw "Dependencia ausente - $target" }
}

function Invoke-DacBuild([string]$Project, [string]$Mode) {
    $log = Join-Path $logs ("{0}-{1}.log" -f [IO.Path]::GetFileNameWithoutExtension($Project), $Mode)
    & $msbuild $Project /t:Build /p:Platform=Win32 "/p:Config=$Mode" /v:normal /nologo *> $log
    $code = $LASTEXITCODE
    Get-Content -LiteralPath $log -Tail 8
    if ($code -ne 0) { throw "Erro no MSBuild - $log" }
}

function Invoke-DacPackages([string]$Mode) {
    $bpl = Join-Path $root "Build\Bpl\Win32\$Mode"
    $dcp = Join-Path $root "Build\Dcp\Win32\$Mode"
    $runtime = Join-Path $root "Build\Dcu\Win32\$Mode\DACSkiaComponentsRuntime"
    $options = if ($Mode -eq 'Debug') { @('-DDEBUG','-$D+','-$L+','-$O-','-$W+') }
        else { @('-DRELEASE','-$D-','-$L-','-$O+') }
    $namespace = '-NSSystem;Xml;Data;Web;Soap;Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;Winapi;System.Win;Data.Win;Datasnap'
    $packages = '-LUrtl;vcl;vclimg;dbrtl;vcldb;Skia.Package.VCL;Skia.Package.RTL'
    $search = "$dcp;$runtime;$skia;$SkiaRoot\Source;$SkiaRoot\Source\VCL;$lib;$env:BDSCOMMONDIR\Dcp"
    Push-Location -LiteralPath (Join-Path $root 'Package')
    try {
        foreach ($name in 'DACSkiaComponentsRuntime','DACSkiaComponentsDesign') {
            $dcu = Join-Path $root "Build\Dcu\Win32\$Mode\$name"
            $log = Join-Path $logs "$name-$Mode.log"
            New-Item -ItemType Directory -Path $dcu -Force | Out-Null
            # O design usa o DCP e as DCUs do runtime gerados nesta passagem.
            $flags = if ($name -eq 'DACSkiaComponentsRuntime') {
                @('-B', "-U$search;..\Source\Core;..\Source\Windowing;..\Source\Controls;..\Source\DesignSystem;..\Source\Skia;..\Source\Hooks")
            } else {
                @("-U$search;..\Source\DesignTime", '-LUDACSkiaComponentsRuntime;designide')
            }
            & $compiler --no-config -Q '-TX.bpl' @flags @options $packages $namespace "-LE$bpl" "-LN$dcp" "-NU$dcu" "$name.dpk" *> $log
            $code = $LASTEXITCODE
            Get-Content -LiteralPath $log -Tail 8
            if ($code -ne 0) { throw "Erro no dcc32 - $log" }
        }
    } finally {
        Pop-Location
    }
}

function Invoke-DacDemo([string]$Mode) {
    $dir = Join-Path $root "Build\Exe\Win32\$Mode"
    $evidence = Join-Path $logs "Demo\Win32\$Mode"
    $arguments = @('-validar-skia', '-evidencias-locais')
    if ($Capturar) { $arguments += '-capturar' }
    $process = Start-Process -FilePath (Join-Path $dir 'Demo.exe') -WorkingDirectory $evidence -ArgumentList $arguments -WindowStyle Normal -PassThru
    if (-not $process.WaitForExit(60000)) { throw "Demo aguardando resposta. PID $($process.Id)" }
    $log = Join-Path $evidence 'ValidacaoSkia.log'
    Get-Content -LiteralPath $log -Tail 12
    if (($process.ExitCode -ne 0) -or ((Get-Content -LiteralPath $log -Tail 1) -ne 'PASS Demo')) {
        throw "Falha na galeria - $log"
    }
}

function Invoke-DacUIA([string]$Mode, [string]$Case, [string[]]$Options) {
    $dir = Join-Path $root "Build\Exe\Win32\$Mode"
    $evidence = Join-Path $logs "Demo\Win32\$Mode"
    $arguments = @('-validar-uia', '-evidencias-locais') + $Options
    $path = 'ValidacaoUIA.log'
    $expected = 'PASS UIA 32/32'
    if ($Case -eq 'reversao') { $expected = 'PASS UIA REVERSAO' }
    if ($Case -eq 'base') {
        $path = 'ValidacaoUIA-base.log'
        $expected = 'BASE UIA'
    }
    $log = Join-Path $evidence $path
    Write-Output "UI Automation $Mode $Case"
    $process = Start-Process -FilePath (Join-Path $dir 'Demo.exe') -WorkingDirectory $evidence -ArgumentList $arguments -WindowStyle Normal -PassThru
    if (-not $process.WaitForExit(120000)) { throw "Demo aguardando resposta. PID $($process.Id)" }
    $lines = Get-Content -LiteralPath $log
    $lines | Select-Object -Last 2
    if ($Case -notin @('base','claro')) {
        Copy-Item -LiteralPath $log -Destination (Join-Path $evidence "ValidacaoUIA-$Case.log") -Force
    }
    if (($process.ExitCode -ne 0) -or ($lines[-1] -ne $expected) -or ($lines[0] -ne "Demo UIA Win32 pid=$($process.Id)")) {
        $lines | Select-String -Pattern '^FAIL'
        throw "Falha no UI Automation - $log"
    }
}

$environment = @{
    BDS = $BdsRoot
    BDSINCLUDE = "$BdsRoot\include"
    BDSCOMMONDIR = "$env:PUBLIC\Documents\Embarcadero\Studio\19.0"
    SKIADIR = $SkiaRoot
    FrameworkDir = $framework
    FrameworkVersion = 'v3.5'
    LANGDIR = 'EN'
    Path = "$framework;$BdsRoot\bin;$env:PUBLIC\Documents\Embarcadero\Studio\19.0\Bpl;$env:Path"
}
$previous = @{}
Push-Location -LiteralPath $root
try {
    foreach ($key in $environment.Keys) {
        $previous[$key] = [Environment]::GetEnvironmentVariable($key)
        [Environment]::SetEnvironmentVariable($key, $environment[$key])
    }
    New-Item -ItemType Directory -Path $logs -Force | Out-Null
    foreach ($mode in $Config) {
        Write-Output "DAC Win32 $mode"
        Invoke-DacBuild 'Package\DACSkiaComponents.dproj' $mode
        Invoke-DacPackages $mode
        Invoke-DacBuild 'demo\Demo.dproj' $mode
        if ($Validar -or $Capturar) { Invoke-DacDemo $mode }
        if ($ValidarUIA) {
            Invoke-DacUIA $mode 'base' @('-uia-base')
            Invoke-DacUIA $mode 'reversao' @('-uia-sem-botoes')
            if ($mode -eq 'Release') {
                Invoke-DacUIA $mode 'nativa' @('-uia-completo','-janela-nativa')
                Invoke-DacUIA $mode 'sistema' @('-uia-completo','-janela-sistema')
            }
            Invoke-DacUIA $mode 'escuro' @('-uia-completo','-uia-escuro')
            Invoke-DacUIA $mode 'claro' @('-uia-completo')
        }
    }
} finally {
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key, $previous[$key]) }
    Pop-Location
}
