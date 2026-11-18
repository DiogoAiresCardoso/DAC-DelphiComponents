param(
    [string]$BdsRoot = 'C:\Program Files (x86)\Embarcadero\Studio\19.0',
    [string]$SkiaRoot = 'M:\Delphi Componentes\Skia4Delphi',
    [string]$OutputDirectory = 'Build\PaginationLayout'
)
$ErrorActionPreference = 'Stop'
$paginationRepo = Split-Path -Parent $PSScriptRoot
$paginationOutput = Join-Path $paginationRepo $OutputDirectory
$paginationDcu = Join-Path $paginationOutput 'dcu'
$paginationCompiler = Join-Path $BdsRoot 'bin\dcc32.exe'
$paginationSources = @('Core', 'DesignSystem', 'Skia', 'Controls', 'Hooks') |
    ForEach-Object { Join-Path $paginationRepo "Source\$_" }
$paginationSources += (Join-Path $SkiaRoot 'Source'), (Join-Path $SkiaRoot 'Source\VCL'),
    (Join-Path $BdsRoot 'lib\win32\release')
$paginationUnits = $paginationSources -join ';'
New-Item -ItemType Directory -Force -Path $paginationOutput, $paginationDcu | Out-Null

Push-Location $paginationRepo
try {
    $paginationArgs = @('-B', '-Q', '-$R+',
        '-NSSystem;Xml;Data;Web;Soap;Vcl;Vcl.Imaging;Winapi',
        "-U$paginationUnits", "-I$(Join-Path $SkiaRoot 'Source')",
        "-NU$paginationDcu", "-E$paginationOutput", 'Tests\DACPaginationLayoutTests.dpr')
    & $paginationCompiler @paginationArgs 2>&1 |
        Tee-Object -FilePath (Join-Path $paginationOutput 'build.log')
    if ($LASTEXITCODE -ne 0) { throw 'Pagination Win32 build failed.' }
    Copy-Item -LiteralPath (Join-Path $SkiaRoot 'Binary\Shared\Win32\sk4d.dll') `
        -Destination $paginationOutput -Force
    & (Join-Path $paginationOutput 'DACPaginationLayoutTests.exe') `
        (Join-Path $paginationOutput 'Evidence') 2>&1 |
        Tee-Object -FilePath (Join-Path $paginationOutput 'results.log')
    if ($LASTEXITCODE -ne 0) { throw 'Pagination layout tests failed.' }
}
finally { Pop-Location }
