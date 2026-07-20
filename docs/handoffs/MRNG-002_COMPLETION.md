# MRNG-002 Completion Report (ADR-016 formatı)

Tarih: 2026-07-20 · Amaç: NotebookLM ingestion + audit. Write-only; sonraki task'larda zorunlu okunmaz.

## 1. Task ID
MRNG-002

## 2. Task adı
Build ve deploy akışının kurulması.

## 3. Base commit
`a26e0f7` (MRNG-001 final commit).

## 4. Final commit
`6166f6a`; durum/süreç güncellemeleri: `be02704`, `7516219`.

## 5. Uygulanan kapsam
Deploy aracının kesinleştirilmesi (Roblox Studio MCP proxy; Rojo yok), source-of-truth kuralları, local source → Studio akışı, yanlış-place koruması (kimlik ön kontrolü + kayıtlı beklenen değerler), doğrulama scriptleri, deploy öncesi güvenlik kontrolleri, deploy sonrası zorunlu bayt-eşitlik doğrulaması, rollback yöntemi, builds/ yönetimi, generated dosya politikası — `docs/DEPLOY.md`'de belgelendi ve canlı round-trip testiyle kanıtlandı.

## 6. Kapsam dışı bırakılan maddeler
Gameplay kodu deploy'u (yetki yok); Rojo (0.3 kapısı); publish/PlaceId kaydı (publish sonrası); CI/otomatik pipeline (solo akışta gereksiz).

## 7. Oluşturulan dosyalar
`docs/DEPLOY.md`, `src/ReplicatedStorage/Shared/DeployCheck.luau`, `docs/handoffs/CURRENT_HANDOFF.md` (sonradan ADR-015/016 ile insan-okur indekse dönüştürüldü).

## 8. Değiştirilen dosyalar
`docs/DEPLOY.md` (place kimliği gerçek değerlerle güncellendi).

## 9. Silinen dosyalar
Repo'da yok. Studio'da: geçici `ReplicatedStorage.MRNG002_DeployCheck_TEMP` ModuleScript'i doğrulama sonrası silindi (ReplicatedStorage child=0'a döndü).

## 10. Gerçekleşen mimari kararlar
Deploy aracı = MCP proxy (`multi_edit`/`execute_luau` yazım, `script_read` doğrulama), ADR-001 hibrit modeli uygulandı. Kod source-of-truth git `src/` (LF, UTF-8, `.gitattributes` zorluyor); world = place dosyası.

## 11. Contract değişiklikleri
Deploy contract'ı bağlayıcı oldu: (a) ön kontrol — tek Studio oturumu + place kimliği (DataModel adı/PlaceId) eşleşmesi, uyuşmazlıkta DUR; (b) yazım — inspect-önce, D2 hiyerarşisi; (c) doğrulama — her script geri okunur, CRLF→LF normalize bayt-eşitlik ŞART, en fazla 1 yeniden deneme; (d) kayıt. Yol eşlemesi: `Ad.luau`=ModuleScript, `Ad.server.luau`=Script, `Ad.client.luau`=LocalScript.

## 12. Çalıştırılan komutlar
MCP: `list_roblox_studios`, `get_studio_state`, `execute_luau` (place kimliği + RS envanteri; checksum; require testi; geçici modül silme), `multi_edit` (modül oluşturma), `script_read` (geri okuma). Yerel: PowerShell SHA/polinom checksum hesabı; `git add/commit/push`.

## 13. Preflight sonucu
PASS: tek Studio oturumu bağlı (Place1.rbxl, Edit modu); place kimliği doğrulandı (Name=Place1.rbxl, PlaceId=0, GameId=0); ReplicatedStorage başlangıçta boş (temiz zemin).

## 14. Test sonuçları
PASS — round-trip: DeployCheck.luau (749 bayt; Türkçe karakter/tab/escape içerir) Studio'ya yazıldı; `script_read` içeriği birebir; polinom checksum yerel=Studio=1195772839, uzunluk 749=749; modül `require` ile yüklendi (`echo("ok")`, MARKER doğru). PASS — temizlik: geçici modül silindi, RS child=0.

## 15. Playtest sonuçları
Uygulanamaz (gameplay yok; Edit modu doğrulaması yeterli).

## 16. Build sonucu
PASS (build = src↔Studio eşitliği; round-trip kanıtı; ayrı build artefaktı üretilmez).

## 17. Deploy sonucu
Doğrulama deploy'u BAŞARILI ve kasıtlı geri alındı; kalıcı deploy edilmiş script YOK.

## 18. Başarısız kontroller
Yok.

## 19. Bilinen bug'lar
Yok.

## 20. Açık riskler
R-15 deploy drift (doğrulama atlanırsa sessiz sapma — her deploy'da bayt-eşitlik zorunlu). MCP deploy Studio AÇIK ister, place yedeği Studio KAPALI ister (aynı anda olmaz). Deploy sonrası kalıcılık için kullanıcının Studio'da Save yapması gerekir (MCP dosyaya kaydedemez).

## 21. Ertelenen maddeler
Rojo değerlendirmesi (0.3 başı; kriter: >40 script veya tekrarlayan deploy hatası). PlaceId/GameId kaydının publish sonrası güncellenmesi.

## 22. Studio/repository senkronizasyon durumu
SENKRON: Studio'da kalıcı script yok; `src/`te yalnız DeployCheck.luau (kasıtlı deploy edilmemiş); place dosyası değişmedi.

## 23. Place publish durumu
Publish EDİLMEDİ (PlaceId=0).

## 24. DataStore yazma durumu
Hiçbir veri yazılmadı.

## 25. Kabul kriterlerinin PASS/FAIL durumu
- Build/deploy aracı kesinleşti: **PASS** · Source-of-truth kuralı: **PASS** · Local source → Studio akışı: **PASS** · Yanlış-place riski azaltıldı: **PASS** · Doğrulama scriptleri: **PASS** (src-manifest.ps1, backup-place.ps1) · Belgelenmiş minimum komutlu süreç: **PASS** (docs/DEPLOY.md) · Deploy öncesi güvenlik kontrolleri: **PASS** · Deploy sonrası doğrulama: **PASS** (bayt-eşitlik kanıtı) · Rollback yöntemi: **PASS** · builds/ yönetimi: **PASS** · Generated dosya politikası: **PASS** · Backlog kriteri "örnek modül gidiş-dönüş birebir aynı": **PASS** (kanıtlı).

## 26. PROJECT_STATE.json güncelleme özeti
lastCompletedTask=MRNG-002; buildStatus=pass; testStatus=pass; deployStatus=roundtrip_verified_no_permanent_deploy; studioSynced=true; placePublished=false; dataStoreWritten=false; nextPlannedTask=MRNG-003 (nextTaskAuthorized=false).

## 27. NotebookLM'e aktarılacak kısa gerçek durum güncellemesi
"MRNG-002 tamamlandı (base a26e0f7 → final 6166f6a): MCP tabanlı deploy akışı kuruldu ve kanıtlandı — DeployCheck.luau round-trip bayt-eşit (len=749, checksum=1195772839), geçici modül silindi, Studio temiz/senkron. Deploy contract'ı docs/DEPLOY.md'de (kimlik ön kontrolü → yazım → zorunlu bayt-eşitlik → kayıt). Place kimliği: Place1.rbxl, PlaceId=0. Kabul kriterlerinin tamamı PASS; publish yok, DataStore yazımı yok."
