# 06 — Sürüm Roadmap'i 0.1 → 0.6

Tarih: 2026-07-20
Dağılım bağımlılık/risk/test edilebilirlik üzerinden yeniden tasarlandı; önceki konuşmalardaki dağılımlar bağlayıcı değildir.
Genel kurallar: her sürüm sonunda oyun açılır ve baştan sona test edilir; yarım sistem bırakılmaz; şema değişen sürüm migration'ını kendi içinde taşır; 0.5 sonunda core loop final asset'siz closed alpha'ya hazırdır; 0.6 yalnızca presentation'dır.

---

## 0.1 — Çekirdek İskelet ve Server-Authoritative Roll

**Amaç:** Oyunun omurgasını (yapı + remote güvenliği + RNG) kurup ilk roll'u uçtan uca çalıştırmak.
**Oyuncunun gördüğü:** Spawn ol → Roll butonuna bas → placeholder reveal metni → sonuç oturum envanterinde listelenir; odds ekranı gerçek oranları gösterir.

- **Kapsam:** D2 klasör iskeleti; `Config`, `Types`, `RarityConfig` (katman `tierWeight` + ordinal rank alanlarıyla), `MutationCatalog` (≥12 placeholder mutation, tüm slotlar temsil edilir), `HookRegistry` taslağı (hook-ID kelime hazinesi — API sözleşmesi değil), `RNGShared`, `RNGEngine` (+simülasyon aracı + RNGShared↔RNGEngine eşdeğerlik testi), `RollService` (TTL'li aktif-roll kilidi), `RateLimiter`, `Validators`, `Remotes` (RollRequest/RollResult/ProfileReady/StateSync), oturum-içi envanter (kalıcılık YOK), placeholder tek ekran UI (kodla üretilen ScreenGui: Roll butonu, sonuç metni, odds listesi), `DevTools` temel komutları, rig doğrulaması (MRNG-004: R15 teyidi), StreamingEnabled kararının sabitlenmesi (açık kalır; kod streaming-safe yazılır), git repo + `src/` deploy akışı.
- **Kapsam dışı:** persistence, equip, ekonomi, çoklu oyuncu görselleri, mobile input özel işi, her türlü final görsel.
- **Bağımlılık:** yok (ilk sürüm). Git reposu bu sürümün 1. görevidir.
- **Explorer/dosya değişikliği:** D2 hiyerarşisi ilk kez kurulur; Workspace'e yalnızca `Map` klasörü + Roll etkileşim bölgesi (placeholder Part) eklenir.
- **Data schema:** yok (bilinçli olarak — persistence 0.2'de şema v1 ile başlar; migration borcu oluşmaz).
- **Remote/network:** RollRequest, RollResult, StateSync (D6 şemaları).
- **Server:** RNG, roll akışı, rate limit, validation. **Client:** istek + reveal state + placeholder UI.
- **Placeholder sunum:** metin tabanlı reveal (renk = rarity rengi `RarityConfig`'ten).
- **Migration:** yok.
- **Test planı:** RNG simülasyonu (10^6 çekiliş, tolerans D8), Validators birim testleri, solo playtest checklist. **Multiplayer:** 2-player smoke (roll'lar bağımsız mı). **Security:** T-01/02/03/14/15 fuzz. **Performans:** temel FPS gözlemi.
- **Analytics:** henüz yok (0.3).
- **Edge cases:** roll sırasında karakter ölümü; cooldown bitmeden istek; storage kavramı olmadığından envanter üst sınırı yalnız oturum belleği.
- **Riskler:** MCP deploy akışının ilk kez denenmesi (R-15); rig doğrulaması (R-04 ilk verisi).
- **DoD:** simülasyon toleransta (gözlenen frekans == gösterilen odds; D8 tek formül); RNGShared↔RNGEngine eşdeğerlik testi geçer; fuzz temiz; solo playtest'te 50 ardışık roll **hatasız** (tanım: 0 console error, 0 yakalanmamış pcall, 0 state tutarsızlığı — envanter sayısı == roll sayısı); `src/` ↔ Studio eşitliği **satır-hash karşılaştırma komutuyla** doğrulanmış (MRNG-002 aracı); tüm dosyalar `--!strict`.
- **Acceptance:** "Studio'da Play → 60 sn içinde ilk roll → sonuç + gerçek odds görünür" senaryosu kayıtla kanıtlanır.
- **Demo:** solo playtest videosu/çıktısı: 5 roll, 1 rate-limit reddi, odds ekranı.
- **Rollback:** git revert + place'in 0.1-öncesi kopyası (`builds/`).
- **Geçiş kapısı:** DoD + kullanıcı publish kararı (0.2 DataStore için PlaceId şart, S-1).

---

## 0.2 — Persistence, Envanter ve Equip v1

**Amaç:** Oyuncu verisini güvenli kalıcılığa bağlamak; envanter + equip'i gerçek sistem yapmak.
**Oyuncunun gördüğü:** Roll'lar çıkış-giriş sonrası duruyor; mutasyon equip edince karakterde placeholder görsel değişiyor; storage doluluğu görünüyor.

- **Kapsam:** ProfileStore vendorlama (ADR-004 kapısı burada kesinleşir), `DataService` (load/save/lock/read-only mod [TÜM yazımlar kapalı + save yasağı]/karantina/load-cooldown/**profil-başına seri yürütme kuyruğu** — T-18 önlemi burada doğar), şema v1 + migration çerçevesi (ileri-versiyon karantinası dahil, T-23), `InventoryService` (storage cap, duplicate → AutoShards temeli — Shards bakiyesi alan olarak var, harcama 0.3'te), `EquipService` **server-side görsel uygulamayla** (accessory/renk/scale server'da uygulanır → replikasyon 0.4'te bedavaya gelir; feasibility düzeltmesi) + respawn'da idempotent yeniden uygulama, FullForm bastırma kuralı, autosave/BindToClose, EquipRequest remote'u.
- **Kapsam dışı:** upgrade satın alma, collection index, duyuru, diğer oyuncularda görsel replikasyon (0.4).
- **Bağımlılık:** 0.1; **place publish edilmiş olmalı** (S-1).
- **Data schema:** v1 tanımlanır (D7). Migration çerçevesi + v0→v1 örnek fixture'ı (boş profil).
- **Remote:** EquipRequest eklenir (SalvageRequest ekonomiyle birlikte 0.3'e taşındı — 0.2'de test edilecek gerçek davranışı yoktu); ProfileReady tam-snapshot bu sürümde gerçek veriye bağlanır; StateSync delta'ları genişler.
- **Placeholder sunum:** slot başına 1 belirgin placeholder görsel (renkli part/accessory) — "equip çalıştı"nın gözle kanıtı.
- **Test:** rejoin/disconnect, DataStore fail/retry (mock fail), read-only mod, migration fixture, equip/unequip race, respawn sonrası görsel bütünlük. Multiplayer: 2 client'ta bağımsız profiller. Security: T-07, T-16, T-04 (ilk kez equip yüzeyi).
- **Edge cases:** load başarısızken roll denemesi (reddedilir + UI açıklar); BindToClose 30 sn penceresi; profil karantinası.
- **Riskler:** R-05 (data loss) bu sürümün ana riski; kütüphane entegrasyon hataları.
- **DoD:** 10 çık-gir döngüsünde veri kaybı 0; kill-server senaryosunda son autosave kurtarılır; read-only mod kanıtlı; leak yok (respawn testi).
- **Acceptance:** "roll → çık → gir → envanter aynı; equip → respawn → görsel duruyor" kayıtla.
- **Rollback:** git + 0.1 place kopyası; DataStore şema v1 geriye dönük ek alan içermediğinden veri riski yok.
- **Geçiş kapısı:** DoD + veri sağlığı telemetrisinin (log düzeyinde) temiz olması.

---

## 0.3 — Ekonomi, Progression ve Sosyal Çekirdek

**Amaç:** Roll'u anlamlı kılan harcama/ilerleme döngüsünü ve ilk sosyal geri bildirimi kurmak.
**Oyuncunun gördüğü:** Shards kazanıyor/harcıyor; Luck/RollSpeed/Storage yükseltiyor; Collection Index doluyor; birinin Epic+ roll'u tüm server'a duyuruluyor.

- **Kapsam:** `EconomyService` (Shards akışı, salvage aktif, artan maliyet eğrileri), `ProgressionService` (3 upgrade hattı + collection index), luck'ın RNG'ye bağlanması (D8 önbellekli tablolar), `SocialService.announce` (chat + bildirim), PurchaseUpgradeRequest remote, `AnalyticsService` + D10 event'lerinin ilk seti, audit log akışı, ekonomi bilanço simülasyonu (`tools/economy_sim.luau`).
- **Kapsam dışı:** leaderboard, inspect, daily objective (0.4); pity (0.5).
- **Bağımlılık:** 0.2 (kalıcı bakiye/seviye).
- **Data schema:** v1→v2: `luckLevel` vb. zaten v1'de; v2 yalnızca `collection`/`stats` genişlemesi gerekirse — gerekiyorsa migration aynı sürümde.
- **Remote:** SalvageRequest (0.2'den taşındı), PurchaseUpgradeRequest; AnnounceRare (S→C, sunucu-geneli 1/sn throttle + coalescing). Ek kapsam: FTUE yönlendirme v1 (parlayan hedef/ok — `ftue_step` funnel'ının ölçtüğü akışı fiilen üreten minimal yönlendirme).
- **Placeholder sunum:** duyuru = düz metin banner; upgrade UI = kodla üretilen liste.
- **Test:** ekonomi simülasyonu (1 saatlik oturum net akış bandı), upgrade race/çift satın alma, luck etkisinin simülasyonla doğrulanması (luck N'de gözlenen dağılım), announce flood (aynı anda 3 rare). Security: T-06, T-11. Analytics event'lerinin panelde göründüğünün doğrulanması.
- **Edge cases:** bakiye yetersizken istek; max seviyede istek; envanter tam doluyken duplicate (AutoShards devrede).
- **Riskler:** R-06 (ekonomi dengesi), R-02 (loop hâlâ sığ ise sinyal burada alınır).
- **DoD:** bilanço simülasyonu hedef bantta; luck matematiği simülasyonla kanıtlı; fuzz temiz; analytics event'leri akıyor.
- **Acceptance:** "20 dk'lık oturumda: en az 2 upgrade satın alındı, collection'a en az 5 yeni giriş eklendi, en az 1 rare duyurusu tüm client'larda görüldü, salvage ile en az 1 duplicate Shards'a çevrildi" senaryosu kayıtla.
- **Rollback:** git + 0.2 place kopyası; v2 migration varsa geri alma notu decision log'a.
- **Geçiş kapısı:** DoD + ekonomi katsayılarının Config'te tek tabloda olduğunun denetimi.

---

## 0.4 — Multiplayer Görünürlük, Zone'lar, İçerik Pipeline'ı ve Girdi

**Amaç:** Oyunu "başkalarıyla aynı dünyada" hissettirmek ve içerik/platform ölçeklenmesini açmak.
**Oyuncunun gördüğü:** Diğer oyuncuların mutasyonları görünüyor; inspect çalışıyor; 2. zone açılıyor; daily objective var; mobilde rahat oynanıyor; koleksiyon leaderboard'u var.

- **Kapsam:** equip görsellerinin doğrulanması ve LOD (uygulama 0.2'den beri server-side olduğundan replikasyon zaten çalışır; bu sürümde LOD mesafe kapatması, late-join/stream-in reapply doğrulaması ve çıkışta temizlik yapılır), InspectRequest (whitelist yanıt), showcase podyumları (placeholder), `Map/` altında 2 zone placeholder geometrisi + zone pool'ların RNG'ye bağlanması (önbellek anahtarı `(luck, zone, event)`), daily objective, OrderedDataStore leaderboard, titles v1, `validate_catalog` zorunlu adımlaştırma, `InputController` (dokunmatik butonlar — console mapping 0.5'e alındı; 0.4 yükü hafifletildi), `PerfProbe` enstrümantasyonu, streaming regresyon senaryoları (stream-out/in'de görsel reapply, roll bölgesi stream-out davranışı).
- **Kapsam dışı:** pity, monetization, hook contract freeze (0.5).
- **Bağımlılık:** 0.3 (collection/ekonomi verisi leaderboard ve daily için).
- **Data schema:** v2→v3: `daily`, `titles` alanları; migration aynı sürümde.
- **Remote:** InspectRequest (RF); StateSync genişlemesi.
- **Server:** replikasyon kaynağı; **Client:** diğer karakterlere görsel uygulama + LOD.
- **Test:** Start Server + 3 Players (görsel replikasyon, **late-join**: sonradan giren oyuncu mevcut equip'leri görür, announce, inspect, oyuncu çıkış temizliği), zone geçişi + streaming reapply senaryoları, mobile emülasyon + gerçek Android **ve iOS** cihaz smoke (layout emülatörde, performans gerçek cihazda), leaderboard yazım hataları + iki-sunucu yayılım gözlemi, daily reset saati (UTC + reset anında online oyuncu). Security: T-05, T-13, T-20. Performans: 05'teki tüm bütçelerin ilk tam ölçümü (mantık testleri lokal multi-client; performans sayıları yayınlanmış place + gerçek cihazda).
- **Edge cases:** inspect edilen oyuncu tam o anda çıkarsa; zone'da hiç enabled mutation kalmazsa (katalog kill-switch senaryosu → fallback: global pool); leaderboard servis hatası (sessiz degrade).
- **Riskler:** R-07 (mobile performans) ana ölçüm burada; R-03 (içerik maliyeti) pipeline ile düşürülür.
- **DoD:** 15-player testte bütçeler yeşil; replikasyon leak'siz (oyuncu çıkışında görseller temizlenir); validate_catalog CI-adımı zorunlu; mobilde core loop tamamlanabilir.
- **Acceptance:** 3 gerçek client'lı kayıt: A'nın equip'i B'de görünür, B inspect eder, C duyuruyu görür.
- **Rollback:** git + 0.3 place kopyası.
- **Geçiş kapısı:** DoD + performans raporu (PerfProbe çıktısı) dosyalanmış.

---

## 0.5 — Sertleştirme, Monetization Temeli, Hook Freeze ve Alpha Hazırlığı

**Amaç:** Teknik borcu kapatmak, güvenliği kanıtlamak, 0.6'nın sözleşmelerini dondurmak ve closed alpha'ya çıkmak.
**Oyuncunun gördüğü:** Pity sistemi ("X roll'da garanti"), daha akıcı reveal (kanca düzeyinde), stabil ve adil oyun. Görsel hâlâ placeholder — bilinçli.

- **Kapsam:** Pity v1 (D8 + UI açıklaması), `MonetizationService` (ProcessReceipt idempotency, ürün-ID konfig tablosu, test stub'ları — **ürün OLUŞTURULMAZ**), auto-roll/quick-roll'un teknik iskeleti (flag'le kapalı), **hook contract freeze**: `HookBus` API'si (VFX/Audio/Animation/Camera/UI-binding event sözlüğü + katalog `hooks` alan doğrulaması) sürümlenir ve dondurulur, tam fuzz regresyonu (04'ün tamamı), memory leak regresyon paketi, tech debt listesinin kapatılması (bkz. §Teknik Borç), closed alpha checklist + crash/rollback prosedür provası.
- **Kapsam dışı:** her türlü final asset, mağaza görselleri, gerçek ürün oluşturma, yeni oyun sistemi.
- **Bağımlılık:** 0.4.
- **Data schema:** v3→v4: `pity`, `receipts`; migration aynı sürümde.
- **Remote:** yeni remote hedeflenmez; varsa Validators + threat model güncellenir.
- **Test:** 09'daki tüm zorunlu paketlerin tam koşusu; receipt idempotency **mock `ProcessReceipt` çağrılarıyla birim düzeyinde** (aynı purchaseId ×3 → tek grant; ürün oluşturulmadığından Studio test satın alması YAPILAMAZ — gerçek satın alma testi ürünler oluşturulduğunda ayrı yama olarak); pity istatistik testi; 30 dk soak (PerfProbe kayıtlı; bellek ölçümü hedef cihazda); migration zinciri v1→v4 fixture'ları; console gamepad mapping (PC'ye bağlı gamepad ile). "Sıfır kritik hata" tanımı: 04 severity ölçeğinde CRITICAL/SERIOUS sınıfına giren hiçbir bulgu.
- **Edge cases:** pity tetiklenirken event modifier aktifse sıra (D8 zinciri); receipt işlenirken oyuncu çıkarsa (NotProcessedYet).
- **Riskler:** R-13 (0.6'ya borç sarkması) — bu sürümün varlık sebebi; R-08 (reveal yorgunluğu) hook tasarımında dikkate alınır.
- **DoD:** threat model'de kalan tüm maddeler kapalı veya "kabul edilen düşük risk" olarak imzalı; severity high/critical borç 0; hook sözleşme dokümanı yayınlanmış ve HookBus testleri geçiyor; closed alpha build'i (`builds/Place1_v0_5.rbxl`) alınmış.
- **Acceptance:** "final asset'siz closed alpha oynanışı: FTUE→roll→equip→upgrade→zone→duyuru→rejoin, sıfır kritik hata" tam senaryo kaydı.
- **Rollback:** git + 0.4 place kopyası.
- **Geçiş kapısı:** kullanıcı onayı + hook contract'ların yazılı freeze'i. **Bu kapıdan sonra teknik sistem değişikliği yeni karar kaydı gerektirir.**

---

## 0.6 — Final Presentation (görsel/ses/polish)

**Amaç:** Oyunun tüm sunum katmanını final kaliteye çıkarmak. **0.6 teknik borç kapatma sürümü DEĞİLDİR; core sistem değişikliği YASAKTIR.**
**Kesin sınır:** eksik gameplay, DataStore/inventory işi, networking değişikliği, büyük exploit düzeltmesi, core progression eklenmesi, mobile input sistemi, modül yeniden yazımı 0.6'da YAPILAMAZ. Bu işlerden biri çıkarsa 0.5x yaması olarak ayrıca planlanır.

Pass'ler (her biri ayrı iş paketi; görsel agentlar ancak bu sürümde ve uyarlandıktan sonra çağrılır):

| Pass | İçerik | Sorumlu aday |
|---|---|---|
| Art direction bible | Palet, malzeme dili, rarity renk/ışık kodları, referanslar | art-director (uyarlanmış) + kullanıcı |
| Environment pass | Spawn plazası, zone'ların final geometri/dokusu | world-builder |
| Mutation asset pass | Katalogdaki `assets` alanlarının final accessory/mesh/texture ile doldurulması | ana Claude + insert_asset/generate_mesh değerlendirmesi |
| Character readability | Kalabalıkta rarity'nin okunması; siluet kontrolü | art-director |
| UI art pass | Placeholder UI'ın final görsel diline taşınması (logic'e dokunmadan) | ui-designer |
| UX polish | Akış sürtünmeleri, mikro-etkileşimler | ui-designer + ana Claude |
| Animation pass | Reveal/equip/idle polish animasyonları | ana Claude (HookBus üzerinden) |
| VFX pass | Reveal katman VFX'i, aura'lar, zone ambiyansı (05 bütçeleri içinde) | vfx-designer |
| Lighting pass | Zone mood'ları, post-processing | lighting-director |
| Audio pass | SFX + ambient + müzik; AudioBus kancaları doldurulur | sound-designer |
| Camera/game feel | Reveal kamera koreografisi, shake/fov kancaları | ana Claude |
| Accessibility/readability | Renk körlüğü kontrolü, metin ölçekleri, ses altyazı kararı | ana Claude |
| Mobile/console presentation | Safe area, buton boyutları, konsol odak navigasyonu | ui-designer |
| Screenshot/thumbnail readiness | Showcase sahneleri, tanıtım karesi altyapısı | showcase-photographer (büyük uyarlama sonrası) |
| Final performance regression | 05 bütçelerinin final asset'lerle yeniden ölçümü | roblox-playtester (uyarlanmış) |

0.6 giriş koşulu: 0.5 kapısı imzalı + hook contract'lar dondurulmuş. 0.6 DoD: tüm pass'ler tamam, performans regresyonu yeşil, kullanıcı görsel onayı.

**Bugün 0.6 için hiçbir asset üretilmedi ve üretilmeyecek** (kural: CLAUDE.md).
