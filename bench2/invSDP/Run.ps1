[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Upstream,
    [string]$Destination = (Join-Path $PSScriptRoot ('runs\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))),
    [string]$LicenseFile
)
$ErrorActionPreference='Stop'
$up=(Resolve-Path -LiteralPath $Upstream).Path
$output=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if (Test-Path -LiteralPath $output) { throw "Use a fresh destination: $output" }
$priorLicense=$env:MOSEKLM_LICENSE_FILE
$priorOutput=$env:MASK_TMP
if ($LicenseFile) { $LicenseFile=(Resolve-Path -LiteralPath $LicenseFile).Path }
$matlab=(Get-Command matlab.exe -CommandType Application -ErrorAction Stop).Source
$wolfram=(Get-Command wolframscript.exe -CommandType Application -ErrorAction Stop).Source
$python=(Get-Command python.exe -CommandType Application -ErrorAction Stop).Source
Push-Location -LiteralPath $PSScriptRoot
try {
    if ($LicenseFile) { $env:MOSEKLM_LICENSE_FILE=$LicenseFile }
    $env:MASK_TMP=$output
    & $python -B prepare.py $up $output
    if ($LASTEXITCODE -ne 0) { throw 'Failed to prepare pinned sources' }
    & $matlab -wait -batch "run_mask18(getenv('MASK_TMP'))"
    if ($LASTEXITCODE -ne 0) { throw 'MATLAB failed' }
    $results=Join-Path $output 'results'
    & $python -B decode.py $results
    if ($LASTEXITCODE -ne 0) { throw 'Mask output could not be decoded' }
    & $wolfram -file .\VerifyMask.wls $results
    if ($LASTEXITCODE -ne 0) { throw 'Check unresolved queries or errors' }
    & $python -B summarize.py $results
    if ($LASTEXITCODE -ne 0) { throw 'Could not aggregate results' }
    Write-Output "Saved results under $results"
}
finally {
    $env:MOSEKLM_LICENSE_FILE=$priorLicense
    $env:MASK_TMP=$priorOutput
    Pop-Location
}
