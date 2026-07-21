# backup-place.ps1 - Place1.rbxl'i builds/ altina guvenli, timestamp'li kopyalar (ADR-001).
#
# ONEMLI SINIR (0.5x sync fix, 2026-07-21 dogrulandi): bu script SADECE zaten yerelde var olan
# bir Place1.rbxl anlik goruntusunu YEDEKLER. Yayinlanmis (cloud-backed) bir place'i INDIRMEZ,
# SENKRONLAMAZ ve GUNCELLEMEZ. Yayinlanmis bir place'in GUNCEL durumunu yerel dosyaya almanin
# TEK yolu Studio'da elle "File > Download a Copy" yapmaktir (Studio'da "Save to File" cloud-
# backed bir place icin KULLANILAMAZ - bkz. docs/DEPLOY.md "Bilinen Kisitlar"). Bu script o
# ADIMDAN SONRA calistirilmalidir; calistirilmadan once Place1.rbxl'in GUNCEL oldugu bu script
# tarafindan KANITLANAMAZ - yalniz mevcut dosyanin BOZULMADAN kopyalandigi kanitlanir.
#
# Guvenlik kurallari:
#   1) Place1.rbxl bulunamazsa GUVENLI HATA verir (islem yapmaz).
#   2) Place1.rbxl.lock varken KOPYALAMAZ (Studio acik = dosya tutarsiz olabilir, V-9).
#   3) RobloxStudioBeta sureci calisiyorsa KOPYALAMAZ.
#   4) Kopya sonrasi kaynak VE kopya SHA256 hash'leri ayri ayri kaydedilir ve karsilastirilir;
#      kaynak hash kopyalama sirasinda degismisse veya kopya hash'i kaynakla uyusmuyorsa
#      GUVENLI HATA verir (yaridakalmis kopya silinir).
#   5) Dosya adi otomatik timestamp icerir (ayni -Label ile tekrar calistirmada UZERINE YAZMAZ).
#
# Kullanim: powershell -File tools\backup-place.ps1 -Label v0_5
#   -> builds\Place1_v0_5_<yyyyMMdd_HHmmss>.rbxl uretir

param(
    [Parameter(Mandatory = $true)][string]$Label
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$place = Join-Path $root "Place1.rbxl"
$lock = Join-Path $root "Place1.rbxl.lock"
$buildsDir = Join-Path $root "builds"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$target = Join-Path $buildsDir ("Place1_" + $Label + "_" + $timestamp + ".rbxl")

Write-Output "NOT: Bu script yalniz zaten yerelde var olan Place1.rbxl'i yedekler."
Write-Output "Yayinlanmis place'i INDIRMEZ/SENKRONLAMAZ - guncellik icin once Studio'da"
Write-Output "'File > Download a Copy' yapip Place1.rbxl uzerine kaydedin."
Write-Output ""

if (-not (Test-Path $place)) {
    throw "GUVENLI HATA: Place1.rbxl bulunamadi: $place - islem yapilmadi."
}
if (Test-Path $lock) {
    throw "GUVENLI HATA: Place1.rbxl.lock mevcut - Studio acik gorunuyor. Studio'yu kapatip tekrar deneyin (V-9 kurali: .lock varken kopyalanmaz)."
}
$studio = Get-Process -Name "RobloxStudioBeta" -ErrorAction SilentlyContinue
if ($studio) {
    throw "GUVENLI HATA: RobloxStudioBeta calisiyor (PID: $($studio.Id -join ', ')). Studio'yu kapatip tekrar deneyin."
}
if (Test-Path $target) {
    throw "GUVENLI HATA: Hedef zaten var: $target - uzerine yazilmaz (timestamp cakismasi cok dusuk ihtimal; tekrar deneyin)."
}

New-Item -ItemType Directory -Force $buildsDir | Out-Null

$sourceSize = (Get-Item $place).Length
$sourceMtime = (Get-Item $place).LastWriteTime
$hashBefore = (Get-FileHash $place -Algorithm SHA256).Hash

Copy-Item $place $target

$hashCopy = (Get-FileHash $target -Algorithm SHA256).Hash
$hashAfter = (Get-FileHash $place -Algorithm SHA256).Hash

if ($hashBefore -ne $hashAfter) {
    Remove-Item $target -Force -Confirm:$false
    throw "GUVENLI HATA: kaynak dosya kopyalama sirasinda degisti (hash uyusmadi: once=$hashBefore sonra=$hashAfter). Kopya silindi; tekrar deneyin."
}
if ($hashBefore -ne $hashCopy) {
    Remove-Item $target -Force -Confirm:$false
    throw "GUVENLI HATA: kopya hash'i kaynakla uyusmuyor (kaynak=$hashBefore kopya=$hashCopy). Kopya silindi; diski kontrol edin."
}

Write-Output "OK: $target"
Write-Output "Kaynak (Place1.rbxl): boyut=$sourceSize bayt, mtime=$sourceMtime, SHA256=$hashBefore"
Write-Output "Kopya  ($target): SHA256=$hashCopy (kaynakla BIREBIR eslesiyor)"
Write-Output ""
Write-Output "HATIRLATMA: bu yedegin GUNCELLIGI, yedeklemeden ONCE Place1.rbxl'in gercekten"
Write-Output "'Download a Copy' ile tazelenmis olmasina baglidir - bu script bunu DOGRULAYAMAZ."
