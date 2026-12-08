# Run the official yaml-test-suite (data-2022-01-17) against the yaml12 CLI.
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts/conformance.ps1
#   powershell -ExecutionPolicy Bypass -File scripts/conformance.ps1 -Limit 20
param(
  [int]$Limit = 0
)

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$suite = Join-Path $root "tests/yaml-test-suite-data"

if (-not (Test-Path $suite)) {
  Write-Host "cloning yaml-test-suite data-2022-01-17..."
  git clone --depth 1 --branch data-2022-01-17 https://github.com/yaml/yaml-test-suite.git $suite
}

$env:PATH = "$HOME\.moon\bin;" + $env:PATH
Set-Location $root

$cases = Get-ChildItem $suite -Directory |
  Where-Object { $_.Name -ne ".git" -and (Test-Path (Join-Path $_.FullName "in.yaml")) } |
  Sort-Object Name

if ($Limit -gt 0) {
  $cases = $cases | Select-Object -First $Limit
}

$validPass = 0
$validFail = 0
$errorPass = 0
$errorFail = 0
$failed = @()

foreach ($case in $cases) {
  $file = Join-Path $case.FullName "in.yaml"
  $isErrorCase = Test-Path (Join-Path $case.FullName "error")
  $content = Get-Content -Raw -Encoding UTF8 $file
  $output = & moon run cmd/main -- $content 2>&1 | Out-String
  $parseError = $output -match "parse error"

  if ($isErrorCase) {
    if ($parseError) { $errorPass++ } else { $errorFail++; $failed += ("error/" + $case.Name) }
  } else {
    if ($parseError) { $validFail++; $failed += ("valid/" + $case.Name) } else { $validPass++ }
  }
}

$total = $validPass + $validFail + $errorPass + $errorFail
$rate = if ($total -gt 0) { [math]::Round(100.0 * ($validPass + $errorPass) / $total, 1) } else { 0 }
Write-Host ""
Write-Host "VALID pass=$validPass fail=$validFail"
Write-Host "ERROR pass=$errorPass fail=$errorFail"
Write-Host "TOTAL=$total RATE=$rate%"

if ($failed.Count -gt 0) {
  Write-Host "first failures:"
  $failed | Select-Object -First 20 | ForEach-Object { Write-Host ("  " + $_) }
}

