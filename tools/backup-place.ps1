# backup-place.ps1 — Place1.rbxl'i builds/ altina guvenli kopyalar (ADR-001).
# Guvenlik kurallari:
#   1) Place1.rbxl.lock varken KOPYALAMAZ (Studio acik = dosya tutarsiz olabilir, V-9).
#   2) RobloxStudioBeta sureci calisiyorsa KOPYALAMAZ.
#   3) Kopya sonrasi SHA256 dogrulamasi yapar; kaynak hash kopya oncesi/sonrasi degismisse HATA verir.
# Kullanim: powershell -File tools\backup-place.ps1 -Label v0_1   (builds\Place1_v0_1.rbxl uretir)

param(
    [Parameter(Mandatory = $true)][string]$Label
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$place = Join-Path $root "Place1.rbxl"
$lock = Join-Path $root "Place1.rbxl.lock"
$buildsDir = Join-Path $root "builds"
$target = Join-Path $buildsDir ("Place1_" + $Label + ".rbxl")

if (-not (Test-Path $place)) { throw "Place1.rbxl bulunamadi: $place" }
if (Test-Path $lock) { throw "Place1.rbxl.lock mevcut - Studio acik gorunuyor. Studio'yu kapatip tekrar deneyin (V-9 kurali: .lock varken kopyalanmaz)." }
$studio = Get-Process -Name "RobloxStudioBeta" -ErrorAction SilentlyContinue
if ($studio) { throw "RobloxStudioBeta calisiyor (PID: $($studio.Id -join ', ')). Studio'yu kapatip tekrar deneyin." }
if (Test-Path $target) { throw "Hedef zaten var: $target - uzerine yazilmaz. Farkli bir -Label verin." }

New-Item -ItemType Directory -Force $buildsDir | Out-Null

$hashBefore = (Get-FileHash $place -Algorithm SHA256).Hash
Copy-Item $place $target
$hashCopy = (Get-FileHash $target -Algorithm SHA256).Hash
$hashAfter = (Get-FileHash $place -Algorithm SHA256).Hash

if ($hashBefore -ne $hashAfter) {
    Remove-Item $target -Force -Confirm:$false
    throw "Kaynak dosya kopyalama sirasinda degisti (hash uyusmadi). Kopya silindi; tekrar deneyin."
}
if ($hashBefore -ne $hashCopy) {
    Remove-Item $target -Force -Confirm:$false
    throw "Kopya hash'i kaynakla uyusmuyor. Kopya silindi; diski kontrol edin."
}

Write-Output "OK: $target"
Write-Output "SHA256: $hashCopy"
Write-Output ("Boyut: {0} bayt" -f (Get-Item $target).Length)
