# MRNG-005 Completion Report (ADR-016 formatı)

Tarih: 2026-07-20 · Amaç: NotebookLM ingestion + audit. Write-only; sonraki task'larda zorunlu okunmaz.

## 1. Task ID
MRNG-005

## 2. Task adı
MutationCatalog v1 — placeholder veriler ve yükleme zamanı doğrulama (0.1, Epic E2).

## 3. Base commit
`709a67094a22e4105c7d535029c500976869773d` — implementasyon başında `git rev-parse HEAD` ile doğrulandı; packet base commit'i ile birebir eşleşti.

## 4. Final commit
Bu raporu içeren commit (`git log -1`; NotebookLM güncelleme metninde gerçek hash verilir).

## 5. Uygulanan kapsam
`src/ReplicatedStorage/Shared/MutationCatalog.luau` (--!strict): 14 placeholder mutation (`MUT_*` kalıcı ID'ler), tüm 6 slot ve tüm 5 rarity katmanı temsil ediliyor; Types.Mutation contract'ına tam uyum; deterministik salt veri; yükleme zamanı fail-fast doğrulamaları (ID formatı, duplicate ID, boş displayName, geçersiz rarity, geçersiz slot, pozitif tamsayı weight, geçerli asset alanları, incompatibleWith referans + kendine referans kontrolü, FullForm için EPIC+ katman zorunluluğu — ADR-002 yapısal güvencesi, katman/slot kapsam güvencesi, ≥12 sayı kontrolü); tüm tablolar `table.freeze`; `ById` lookup + `CountByRarity`/`CountBySlot`/`TOTAL_COUNT` test edilebilirlik alanları. Studio'ya deploy + bayt-eşitlik + kalıcılık (Save + cold-reopen).

## 6. Kapsam dışı bırakılan maddeler
Gerçek asset üretimi/yüklemesi (tüm asset alanları placeholder=0; uydurma Roblox ID yok), görsel uygulama, EquipService, RNG motoru (MRNG-006), Remote, DataStore/envanter, gameplay etkisi, ekonomi/monetization verisi — hiçbirine dokunulmadı.

## 7. Oluşturulan dosyalar
`src/ReplicatedStorage/Shared/MutationCatalog.luau`. Studio'da: `ReplicatedStorage.Shared.MutationCatalog` (ModuleScript).

## 8. Değiştirilen dosyalar
Süreç dosyaları: `docs/state/PROJECT_STATE.json`, bu rapor, CURRENT_HANDOFF durum satırı.

## 9. Silinen dosyalar
Yok. Studio'da: negatif test için oluşturulan 5 geçici `MRNG005_NEGTEST_TEMP` klonu her testten hemen sonra silindi (Shared child=4'e döndü; kalıntı yok).

## 10. Gerçekleşen mimari kararlar
Katalog dağılımı: COMMON 4 / UNCOMMON 3 / RARE 2 / EPIC 3 / LEGENDARY 2; slot dağılımı Head 3 / Torso 3 / Arms 2 / Legs 2 / Aura 2 / FullForm 2. FullForm yalnız EPIC+ (load-time assert ile yapısal). Bir örnek çift yönlü incompatibleWith çifti (MUT_MAGMA_FISTS ↔ MUT_GLASS_RIBS) referans doğrulama yolunu canlı tutmak için eklendi. D4'ün genişletilmiş alanları (enabled/limited/salvage/hook) bilinçli olarak MRNG-010/013 görevlerine bırakıldı — mevcut Types contract'ı esas alındı.

## 11. Contract değişiklikleri
Yeni bağlayıcı arayüz: `MutationCatalog.Entries` (frozen dizi), `.ById` (frozen lookup), `.CountByRarity`, `.CountBySlot`, `.TOTAL_COUNT`. MRNG-006 (RNGEngine) katman-içi seçim için `weight` alanına, MRNG-008+ `ById` lookup'a yaslanır. Types/RarityConfig contract'ları değişmedi.

## 12. Çalıştırılan komutlar
`git rev-parse HEAD`, `git status`; NotebookLM `notebook_query` (packet; öncesinde auth kurtarma: `refresh_auth`, `nlm login --manual`, kullanıcı `nlm login`); MCP: `multi_edit` (katalog deploy), `execute_luau` ×4 (pozitif test + checksum; 5 negatif vaka ×2 deneme; cold-reopen doğrulaması), `get_console_output`, `set_active_studio`, `list_roblox_studios`; PowerShell checksum + Studio kapat/aç; `git add/commit/push`.

## 13. Preflight sonucu
PASS: base commit = HEAD (709a670); working tree temiz; bağımlılıklar (`Types.luau`, `RarityConfig.luau`) repo'da mevcut; MRNG-003 ön koşulu tamam; Studio senkron. NOT: Packet alımı öncesi NotebookLM auth süresi doldu — ADR-016 §13 uyarınca plan icat edilmedi, kullanıcıya raporlandı; kullanıcı `nlm login` ile oturumu yeniledi, akış normal devam etti.

## 14. Test sonuçları
- **Bayt-eşitlik:** PASS — yerel=Studio len=6286 checksum=1997762153.
- **Require + kapsam:** PASS — TOTAL=14 (≥12); rarity: COMMON=4 UNCOMMON=3 RARE=2 EPIC=3 LEGENDARY=2 (5/5 katman); slot: Head=3 Torso=3 Arms=2 Legs=2 Aura=2 FullForm=2 (6/6 slot); ById anahtar=id tutarlı; lookup doğru.
- **Frozen davranış:** PASS — kök tablo, Entries ve entry'ye yazma denemeleri pcall ile HATA verdi (3/3 engellendi).
- **Negatif vakalar (fail-fast):** PASS 5/5 — geçici klonlarda duplicate ID / geçersiz rarityId (MYTHIC) / geçersiz slot (Tail) / weight=0 / FullForm+COMMON require'ı engelledi; konsol her vakada beklenen spesifik assert mesajını gösterdi. (Not: pcall Roblox'un sarmalayıcı "error while loading" mesajını döndürür; spesifik mesajlar konsol çıktısıyla kanıtlandı.)
- **Luau strict:** Studio ortamında tip hatası/uyarı gözlenmedi (yerel Luau CLI yok; runtime + require kanıtı).

## 15. Playtest sonuçları
Uygulanamaz (pasif veri modülü; packet §17).

## 16. Build sonucu
PASS (src↔Studio bayt-eşitliği; 4 modülün tümü senkron).

## 17. Deploy sonucu
BAŞARILI ve KALICI (verified_and_saved): deploy + bayt doğrulama → kullanıcı Ctrl+S (Place1.rbxl 64180→66646 bayt, mtime teyitli) → cold-reopen (Studio kapat/aç, yeni oturum d9b1317d): 4 modül kalıcı, katalog checksum birebir, require + frozen yeniden doğrulandı.

## 18. Başarısız kontroller
Yok. (Gecikmeler: NotebookLM auth düşmesi — kullanıcı login'iyle çözüldü; ilk negatif test denemesinde `gsub` Lua pattern'ındaki `-` karakteri eşleşmeyi bozdu — düz metin eşleştirmeyle düzeltildi, testin kendisi değil test aracı hatalıydı.)

## 19. Bilinen bug'lar
Yok.

## 20. Açık riskler
Katman-içi weight değerleri geçici kalibrasyon — MRNG-010 (validate_catalog + 10^6 simülasyon) toleransı doğrulayacak. D4'ün enabled/limited/hook alanları Types'a eklendiğinde katalog şeması genişleyecek (0.4 öncesi; migration değil ekleme). pcall'ın spesifik assert mesajını sarması: RollService hata işleme tasarımında dikkate alınmalı (MRNG-008 notu).

## 21. Ertelenen maddeler
validate_catalog aracı + katman weight-toplamı taşma denetimi + simülasyon (MRNG-010); hook ID alanları (MRNG-013); salvage/limited alanları (0.3+); gerçek asset ID'leri (0.6).

## 22. Studio/repository senkronizasyon durumu
SENKRON (bayt-eşitlik kanıtlı, cold-reopen sonrası): Studio Shared=[Types, Config, RarityConfig, MutationCatalog] = src'deki 4 dosya. Geçici test kalıntısı yok. placeFilePersisted=true.

## 23. Place publish durumu
Publish EDİLMEDİ (PlaceId=0).

## 24. DataStore yazma durumu
Hiçbir veri yazılmadı.

## 25. Kabul kriterlerinin PASS/FAIL durumu
- `MutationCatalog.luau` `--!strict` ile `ReplicatedStorage/Shared` içinde: **PASS**
- ≥12 geçerli Types.Mutation kaydı, ID'ler `MUT_` önekli: **PASS** (14 kayıt)
- Duplicate ID / geçersiz rarity / geçersiz slot engelleri yükleme sırasında aktif: **PASS** (5 negatif vakayla kanıtlı; + weight/FullForm/referans kontrolleri)
- Export edilen tablolar frozen: **PASS** (yazma denemeleri engellendi)
- Tüm 5 katman ve tüm 6 slot en az bir kez kullanıldı: **PASS**
- Tüm asset referansları placeholder (0): **PASS**
- ID üzerinden güvenli lookup: **PASS** (`ById`)
- Test edilebilir sayı ve dağılım: **PASS** (`TOTAL_COUNT`, `CountByRarity`, `CountBySlot`)
- Backlog acceptance "validate_catalog (010) temiz": ERTELENDİ — validate_catalog aracı MRNG-010'da yazılacak; bu task'ın load-time denetimleri onun ön alt kümesini yapısal olarak sağlıyor.

## 26. PROJECT_STATE.json güncelleme özeti
lastCompletedTask=MRNG-005; nextPlannedTask=MRNG-006 (nextTaskAuthorized=false); stateBasedOnCommit=709a670; catalogMutationCount=14 eklendi; deployStatus=verified_and_saved korunuyor.

## 27. NotebookLM'e aktarılacak kısa gerçek durum güncellemesi
"MRNG-005 tamamlandı (base 709a670): MutationCatalog v1 — 14 placeholder mutation (MUT_* kalıcı ID; COMMON 4/UNCOMMON 3/RARE 2/EPIC 3/LEGENDARY 2; 6 slotun tamamı; FullForm yalnız EPIC+; asset=0). Load-time fail-fast doğrulamaları 5 negatif vakayla kanıtlandı; tablolar frozen; bayt-eşitlik + Save + cold-reopen ile kalıcılık doğrulandı. Kabul kriterleri PASS (validate_catalog aracı MRNG-010'a ait). Sıradaki task: MRNG-006 (RNGEngine) veya MRNG-007/MRNG-013 — kullanıcı yetkisi bekliyor."
