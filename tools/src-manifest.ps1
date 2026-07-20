# src-manifest.ps1 — src/ altindaki tum .luau dosyalarinin SHA256 manifestini uretir.
# Deploy oncesi/sonrasi kayit tutmak ve "hangi dosya degisti" sorusunu cevaplamak icin.
# Kullanim: powershell -File tools\src-manifest.ps1            (ekrana yazar)
#          powershell -File tools\src-manifest.ps1 -OutFile x  (dosyaya yazar, UTF-8)
# Not: Hash, CRLF->LF normalizasyonu SONRASI icerige gore hesaplanir; boylece Studio'daki
# Source (LF) ile ayni icerik ayni hash'i uretir.

param(
    [string]$OutFile
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$srcDir = Join-Path $root "src"
if (-not (Test-Path $srcDir)) { throw "src/ bulunamadi: $srcDir" }

$sha = [System.Security.Cryptography.SHA256]::Create()
$lines = @()
$files = Get-ChildItem $srcDir -Recurse -Filter *.luau | Sort-Object FullName
foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $text = [System.Text.Encoding]::UTF8.GetString($bytes)
    $normalized = $text -replace "`r`n", "`n"
    $normBytes = [System.Text.Encoding]::UTF8.GetBytes($normalized)
    $hash = ($sha.ComputeHash($normBytes) | ForEach-Object { $_.ToString("x2") }) -join ""
    $rel = $f.FullName.Substring($root.Length + 1) -replace "\\", "/"
    $lines += "$hash  $rel"
}

if ($files.Count -eq 0) { $lines += "(src/ altinda .luau dosyasi yok)" }

if ($OutFile) {
    ($lines -join "`n") + "`n" | Out-File -FilePath $OutFile -Encoding utf8
    Write-Output "Manifest yazildi: $OutFile ($($files.Count) dosya)"
} else {
    $lines | ForEach-Object { Write-Output $_ }
}
