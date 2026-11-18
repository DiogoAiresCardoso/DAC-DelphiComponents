param(
    [string]$BdsRoot = 'C:\Program Files (x86)\Embarcadero\Studio\19.0',
    [string]$SkiaRoot = 'M:\Delphi Componentes\Skia4Delphi',
    [string]$OutputDirectory = 'Build\Backdrop',
    [switch]$SkipDemo
)
$ErrorActionPreference = 'Stop'
$backdropRepo = Split-Path -Parent $PSScriptRoot
$backdropOutput = Join-Path $backdropRepo $OutputDirectory
$backdropDcu = Join-Path $backdropOutput 'dcu'
$backdropCompiler = Join-Path $BdsRoot 'bin\dcc32.exe'
$backdropSources = @('Core','DesignSystem','Skia','Controls','Hooks') |
    ForEach-Object { Join-Path $backdropRepo "Source\$_" }
$backdropSources += (Join-Path $backdropRepo 'demo'),
    (Join-Path $SkiaRoot 'Source'), (Join-Path $SkiaRoot 'Source\VCL'),
    (Join-Path $BdsRoot 'lib\win32\release')
$backdropUnits = $backdropSources -join ';'
New-Item -ItemType Directory -Force -Path $backdropOutput, $backdropDcu | Out-Null
Push-Location $backdropRepo
try {
    $backdropArgs = @('-B','-Q','-$R+',
        '-NSSystem;Xml;Data;Datasnap;Web;Soap;Vcl;Vcl.Imaging;Winapi',
        "-U$backdropUnits", "-I$(Join-Path $SkiaRoot 'Source')",
        "-NU$backdropDcu", "-E$backdropOutput", 'Tests\DACBackdropTests.dpr')
    & $backdropCompiler @backdropArgs 2>&1 |
        Tee-Object -FilePath (Join-Path $backdropOutput 'build.log')
    if ($LASTEXITCODE -ne 0) { throw 'Backdrop Win32 build failed.' }
    Copy-Item -LiteralPath (Join-Path $SkiaRoot 'Binary\Shared\Win32\sk4d.dll') `
        -Destination $backdropOutput -Force
    & (Join-Path $backdropOutput 'DACBackdropTests.exe') 2>&1 |
        Tee-Object -FilePath (Join-Path $backdropOutput 'results.log')
    if ($LASTEXITCODE -ne 0) { throw 'Backdrop tests failed.' }
    if (!$SkipDemo) {
        $backdropResources = Join-Path $backdropRepo 'Build\Backdrop\Resources'
        New-Item -ItemType Directory -Force -Path $backdropResources | Out-Null
        Push-Location (Join-Path $backdropRepo 'demo-backdrop')
        try {
            & (Join-Path $BdsRoot 'bin\brcc32.exe') `
                "-fo$(Join-Path $backdropResources 'DACBackdropDemo.res')" 'DACBackdropDemo.rc'
            if ($LASTEXITCODE -ne 0) { throw 'Backdrop demo resource build failed.' }
        }
        finally { Pop-Location }
        $backdropDemo = Join-Path $backdropOutput 'Demo'
        $backdropDemoDcu = Join-Path $backdropDemo 'dcu'
        New-Item -ItemType Directory -Force -Path $backdropDemo, $backdropDemoDcu | Out-Null
        $backdropDemoArgs = @('-B','-Q',
            '-NSSystem;Xml;Data;Datasnap;Web;Soap;Vcl;Vcl.Imaging;Winapi',
            "-U$backdropUnits", "-I$(Join-Path $SkiaRoot 'Source')",
            "-NU$backdropDemoDcu", "-E$backdropDemo", 'demo-backdrop\DACBackdropDemo.dpr')
        & $backdropCompiler @backdropDemoArgs 2>&1 |
            Tee-Object -FilePath (Join-Path $backdropDemo 'build.log')
        if ($LASTEXITCODE -ne 0) { throw 'Backdrop demo Win32 build failed.' }
        Copy-Item -LiteralPath (Join-Path $SkiaRoot 'Binary\Shared\Win32\sk4d.dll') `
            -Destination $backdropDemo -Force
        & (Join-Path $backdropDemo 'DACBackdropDemo.exe') '--smoke'
        if ($LASTEXITCODE -ne 0) { throw 'Backdrop demo startup failed.' }
        Write-Host 'PASS Backdrop demo startup'
    }
}
finally { Pop-Location }
