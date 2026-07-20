# MRNG-002 Completion Report

Tarih: 2026-07-20 · Amaç: NotebookLM ingestion + audit kaydı. Bu dosya write-only devir çıktısıdır; sonraki task'larda Claude tarafından geri okunmaz (ADR-015).

## 1. Task ID
MRNG-002 — Build ve deploy akışının kurulması.

## 2. Uygulanan kapsam
Deploy aracının kesinleştirilmesi (MCP tabanlı, Rojo yok), source-of-truth kuralları, local source → Studio akışı, yanlış-place koruması, doğrulama scriptleri, deploy öncesi/sonrası kontroller, rollback yöntemi, builds/ yönetimi, generated dosya politikası — hepsi `docs/DEPLOY.md`'de belgelendi ve round-trip testiyle kanıtlandı.

## 3. Oluşturulan dosyalar
`docs/DEPLOY.md`, `src/ReplicatedStorage/Shared/DeployCheck.luau` (round-trip test modülü; kalıcı olarak Studio'da TUTULMAZ), `docs/handoffs/CURRENT_HANDOFF.md` (sonradan ADR-015 ile ingestion index'e dönüştürüldü).

## 4. Değiştirilen dosyalar
`docs/DEPLOY.md` (place kimliği gerçek değerlerle: DataModel `Place1.rbxl`, PlaceId=0, GameId=0).

## 5. Silinen dosyalar
Repo'da yok. Studio'da: test için oluşturulan `ReplicatedStorage.MRNG002_DeployCheck_TEMP` ModuleScript'i doğrulama sonrası SİLİNDİ (ReplicatedStorage child sayısı=0'a döndü).

## 6. Gerçekleşen mimari kararlar
Deploy aracı: Roblox Studio MCP proxy (`multi_edit`/`execute_luau` yazım, `script_read` doğrulama). Rojo kullanılmıyor; geçiş kapısı 0.3 başı (ADR-001 uyarınca). Kod source-of-truth git `src/` (LF, UTF-8); world source-of-truth place dosyası.

## 7. Contract değişiklikleri
Deploy contract'ı bağlayıcı hale geldi: (a) ön kontrol — tek Studio oturumu + place kimliği (DataModel adı/PlaceId) eşleşmesi, uyuşmazlıkta DUR; (b) yazım — inspect-önce, D2 hiyerarşisine göre; (c) doğrulama — her deploy edilen script geri okunur, CRLF→LF normalize bayt-eşitlik ŞART, en fazla 1 yeniden deneme; (d) kayıt. Yol eşlemesi: `Ad.luau`=ModuleScript, `Ad.server.luau`=Script, `Ad.client.luau`=LocalScript.

## 8. Test sonuçları
Round-trip BAŞARILI: DeployCheck.luau (749 bayt; Türkçe karakter/tab/escape içerir) `multi_edit` ile Studio'ya yazıldı; `script_read` içerik birebir; polinom checksum yerel=Studio=1195772839, len 749=749; modül `require` ile yüklendi (`echo("ok")` döndü, MARKER doğru). Place kimliği doğrulandı (Name=Place1.rbxl, PlaceId=0, GameId=0, ReplicatedStorage başlangıçta ve sonda boş).

## 9. Playtest sonuçları
Uygulanamaz (gameplay yok; Edit modunda doğrulama yeterli).

## 10. Başarısız kontroller
Yok.

## 11. Bilinen bug'lar
Yok.

## 12. Açık riskler
R-15 deploy drift: doğrulama adımı atlanırsa src↔Studio sapması sessiz kalır — her deploy'da bayt-eşitlik zorunlu. MCP deploy'u Studio AÇIK gerektirir, place yedeği Studio KAPALI gerektirir (aynı anda yapılamaz). Deploy sonrası kalıcılık için kullanıcının Studio'da Save yapması gerekir (MCP dosyaya kaydedemez).

## 13. Ertelenen maddeler
Rojo geçiş değerlendirmesi (0.3 başı, kriter: >40 script veya tekrarlayan deploy hatası). PlaceId/GameId kaydı publish sonrası güncellenecek.

## 14. Commit hash'i
`6166f6a` (MRNG-002 + ilk handoff); nihai durum güncellemesi `be02704`.

## 15. Build sonucu
BAŞARILI (round-trip kanıtı; ayrı build artefaktı üretilmez — build = src↔Studio eşitliği).

## 16. Deploy sonucu
Doğrulama deploy'u BAŞARILI ve geri alındı; kalıcı deploy edilmiş script YOK.

## 17. Studio/repository senkronizasyon durumu
SENKRON: Studio'da kalıcı script yok; `src/`te yalnız DeployCheck.luau (kasıtlı deploy edilmemiş). Place dosyası değişmedi; publish yok; DataStore'a yazım yok.

## 18. Kabul kriterlerinin durumu
- Build/deploy aracı kesinleşti ✓ (MCP) · Source-of-truth kuralı ✓ (git src/ = kod, place = world) · Local source → Studio akışı ✓ · Yanlış-place riski azaltıldı ✓ (kimlik ön kontrolü + kayıtlı beklenen değerler) · Doğrulama scriptleri ✓ (src-manifest.ps1, backup-place.ps1) · Belgelenmiş minimum komutlu süreç ✓ (docs/DEPLOY.md) · Deploy öncesi güvenlik kontrolleri ✓ · Deploy sonrası doğrulama ✓ (bayt-eşitlik kanıtı) · Rollback ✓ (git revert+redeploy / builds kopyası) · builds/ yönetimi ✓ · Generated dosya politikası ✓. Backlog kriteri "örnek modül gidiş-dönüş birebir aynı" ✓ KANITLANDI.

## 19. NotebookLM'e aktarılacak kısa güncelleme
"MRNG-002 tamamlandı: MCP tabanlı deploy akışı kuruldu ve kanıtlandı (DeployCheck.luau round-trip bayt-eşit, len=749/checksum=1195772839; geçici modül silindi, Studio temiz). Deploy contract'ı docs/DEPLOY.md'de: place kimliği ön kontrolü → yazım → zorunlu bayt-eşitlik doğrulaması → kayıt. Place kimliği: Place1.rbxl, PlaceId=0. Rollback: kod git revert+redeploy, world builds/ kopyası."

## 20. Sonraki task için gerçek durum değişiklikleri
Deploy altyapısı hazır ve kanıtlı; gameplay kodu deploy edilmiş DEĞİL. `src/`te tek dosya: DeployCheck.luau. ReplicatedStorage boş. MRNG-003+ için kullanıcı yetkisi HENÜZ YOK.
