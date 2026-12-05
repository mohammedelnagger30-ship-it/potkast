# Copies the one-shot migration parts to the clipboard, in order.
# After each copy: paste into the Supabase SQL Editor, click Run, then press Enter here.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\copy-migration-parts.ps1

$ErrorActionPreference = 'Stop'

$partsDir = Join-Path $PSScriptRoot '..\supabase\one_shot'
$parts = Get-ChildItem -LiteralPath $partsDir -Filter 'part_*.sql' | Sort-Object Name

if (-not $parts) {
  throw "No part_*.sql files found in $partsDir. Run: node scripts\build-one-shot-migrations.mjs"
}

Write-Host ""
Write-Host "$($parts.Count) migration parts will be copied one at a time." -ForegroundColor Cyan
Write-Host "For each one: paste into the Supabase SQL Editor, click Run, then come back here."
Write-Host ""

for ($i = 0; $i -lt $parts.Count; $i++) {
  $part = $parts[$i]
  $sql = Get-Content -LiteralPath $part.FullName -Raw -Encoding UTF8
  Set-Clipboard -Value $sql

  Write-Host "[$($i + 1)/$($parts.Count)] Copied $($part.Name) to the clipboard." -ForegroundColor Green
  if ($i -lt $parts.Count - 1) {
    Read-Host "Press Enter AFTER this part succeeds"
  } else {
    Read-Host "Press Enter AFTER the last part succeeds"
  }
}

Write-Host ""
Write-Host "All parts copied. You are done." -ForegroundColor Green
