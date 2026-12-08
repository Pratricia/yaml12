# Parse every example under examples/ and fail if any document is rejected.
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts/check-examples.ps1

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$env:PATH = "$HOME\.moon\bin;" + $env:PATH
Set-Location $root

$files = Get-ChildItem "examples" -File | Where-Object { $_.Name -match '\.ya?ml$' }
if ($files.Count -eq 0) {
  Write-Host "no example files found"
  exit 0
}

$failed = 0
foreach ($file in $files) {
  $content = Get-Content -Raw -Encoding UTF8 $file.FullName
  $output = & moon run cmd/main -- $content 2>&1 | Out-String
  if ($output -match "parse error") {
    Write-Host ("FAIL " + $file.Name)
    $failed++
  } else {
    Write-Host ("OK   " + $file.Name)
  }
}

if ($failed -gt 0) {
  Write-Host ("failed: " + $failed)
  exit 1
}
Write-Host ("ok: " + $files.Count + " examples")
