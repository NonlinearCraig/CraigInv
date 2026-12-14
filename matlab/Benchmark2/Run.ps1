# Run from PowerShell. Optional license file applies only to child processes.
[CmdletBinding()]
param(
    [string]$LicenseFile,
    [string]$Destination = (Join-Path $PSScriptRoot ('runs\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))),
    [ValidateSet('main','ablation','both')][string]$Run = 'both'
)
$ErrorActionPreference='Stop'
$priorLicense=$env:MOSEKLM_LICENSE_FILE
$priorOutput=$env:CRAIGINV_OUTPUT
$Destination=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
$matlab=(Get-Command matlab.exe -CommandType Application -ErrorAction Stop).Source
$wolfram=(Get-Command wolframscript.exe -CommandType Application -ErrorAction Stop).Source
$names=if ($Run -eq 'both') { @('main','ablation') } else { @($Run) }
foreach ($name in $names) {
    $path=Join-Path $Destination $name
    if (Test-Path -LiteralPath $path) { throw "Output already exists. Use a fresh destination. $path" }
}
if ($LicenseFile) { $LicenseFile=(Resolve-Path -LiteralPath $LicenseFile).Path }
Push-Location -LiteralPath $PSScriptRoot
try {
    if ($LicenseFile) { $env:MOSEKLM_LICENSE_FILE=$LicenseFile }
    foreach ($name in $names) {
        $env:CRAIGINV_OUTPUT=Join-Path $Destination $name
        Write-Output "Starting $name in a fresh MATLAB process"
        & $matlab -wait -batch "run_benchmark(getenv('CRAIGINV_OUTPUT'))"
        if ($LASTEXITCODE -ne 0) { throw "MATLAB failed for $name" }
        & $wolfram -file (Join-Path $PSScriptRoot 'Verify.wls') $env:CRAIGINV_OUTPUT
        if ($LASTEXITCODE -ne 0) { throw "Verification failed for $name" }
        Write-Output "Verified $env:CRAIGINV_OUTPUT"
    }
}
finally {
    $env:MOSEKLM_LICENSE_FILE=$priorLicense
    $env:CRAIGINV_OUTPUT=$priorOutput
    Pop-Location
}
