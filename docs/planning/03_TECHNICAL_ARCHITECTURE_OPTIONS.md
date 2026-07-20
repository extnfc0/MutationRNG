# 03 — Teknik Mimari Seçenek Analizi

Tarih: 2026-07-20
Statü: ÖNERİ — seçilen yaklaşımlar `10_DECISION_LOG.md`'de ADR olarak kayıtlı.

## D1. Source-of-Truth ve Senkronizasyon

### Seçenek A — Studio-first
Place dosyası tek gerçek; git'e periyodik script export'u yedek olarak atılır.
- Artı: sıfır kurulum; MCP proxy ile hemen çalışır.
- Eksi: git diff'leri ikincil kopyada; kod kaybı riski place dosyasına bağlı; PR/inceleme akışı zayıf.

### Seçenek B — Filesystem-first (Rojo)
`src/` + `default.project.json` gerçek; Rojo serve ile Studio'ya sync.
- Artı: endüstri standardı, gerçek git workflow, CI olanağı.
- Eksi: Rojo kurulumu/öğrenimi; MCP tabanlı mevcut iş akışıyla iki ayrı senkron mekanizması çakışabilir; Studio'da elle yapılan değişiklik ezilme riski.

### Seçenek C — Hibrit (ÖNERİLEN, ADR-001)
- **Kod için source of truth: git'teki `src/` klasörü** (`.luau` dosyaları). Deploy: Claude Code, MCP `multi_edit`/`execute_luau` ile `src/` içeriğini Studio'daki karşılık gelen instance'lara yazar. Studio'daki script'e elle dokunulmaz; dokunulursa önce `src/`e geri alınır.
- **World objeleri için source of truth: place dosyası**; her sürüm kapısında `builds/Place1_vX_Y.rbxl` kopyası (Studio kapalıyken/Save As ile) alınır.
- Dizin yapısı: `src/` (kod), `docs/` (plan/karar), `tools/` (katalog doğrulama scriptleri), `builds/` (git dışı, `.gitignore`).
- Rollback: kod → git revert + yeniden deploy; world → son sürüm place kopyası.
- **Rojo geçiş kapısı:** 0.3 başında yeniden değerlendirilir (kriter: script sayısı > 40 veya deploy hataları tekrar ederse geç).

Gerekçe: solo geliştirici + Claude Code + çalışan MCP proxy koşullarında en düşük sürtünme; kod git'te metin olarak güvencede; Rojo'ya kapı açık.

## D2. Explorer Yapısı (hedef hiyerarşi)

```
ReplicatedStorage/
  Shared/            -- her iki tarafın gördüğü ModuleScript'ler
    Config.luau            -- oyun sabitleri (tek dosya)
    MutationCatalog.luau   -- TÜM mutation tanımları (data-driven, D4)
    RarityConfig.luau      -- katman tanımları, renkler, duyuru eşikleri
    Types.luau             -- paylaşılan Luau tip tanımları
    RNGShared.luau         -- SALT odds hesaplama/gösterim matematiği (seçim yapmaz)
    Util/                  -- küçük saf yardımcılar
  Remotes/           -- tüm RemoteEvent/RemoteFunction (script eliyle değil, deploy'da oluşturulur)
ServerScriptService/
  Server/
    Main.server.luau       -- bootstrap: servisleri sırayla init eder
    Services/              -- her biri ModuleScript "service"
      DataService.luau     -- persistence (D7)
      RollService.luau     -- roll akışı + RNGEngine kullanımı
      InventoryService.luau
      EquipService.luau
      EconomyService.luau  -- Shards, salvage, upgrade satın alma
      ProgressionService.luau -- luck/speed/storage seviyeleri, collection, daily
      SocialService.luau   -- announce, inspect, leaderboard (0.3+)
      MonetizationService.luau -- receipt işleme (0.5)
      AnalyticsService.luau    -- event gönderimi (0.3)
    RNGEngine.luau         -- server-only seçim algoritması + audit log
    RateLimiter.luau
    Validators.luau        -- remote payload şema doğrulama
ServerStorage/
  DevTools/               -- yalnızca Studio/test komutları (production'da pasif)
StarterPlayer/StarterPlayerScripts/
  Client/
    ClientMain.client.luau
    Controllers/
      RollController.luau      -- roll isteği + reveal state
      InventoryController.luau
      CharacterVisualController.luau -- YALNIZ yerel cila (LOD mesafe kontrolü, 0.6 reveal sunumu); görsel UYGULAMA server'dadır (D5)
      UIController.luau        -- placeholder UI state binding
      InputController.luau     -- PC/mobile/console girdi soyutlama (0.4)
      HookBus.luau             -- 0.6 sunum kancaları: VFX/Audio/Anim/Camera event bus (0.5'te dondurulur)
StarterGui/
  (0.1-0.5: kod ile üretilen placeholder ScreenGui'ler; statik Gui asset'i tutulmaz)
SoundService/ , Lighting/  -- 0.6'ya kadar şablon halinde
Workspace/
  Map/                    -- placeholder zemin + zone bölgeleri (0.4)
  SpawnLocation (mevcut)
```

Sorumluluk kuralı: her klasörün tek sahibi vardır; `Shared/` yalnızca salt-veri ve saf fonksiyon içerir (server sırrı sızmaz — seçim algoritması ve gerçek weight işleme `RNGEngine` server-only'dir; `MutationCatalog` client'a açık alanlar + gösterim odds'u içerir, bkz. D4).

## D3. Kod Organizasyonu

- **Katmanlar:** Shared definitions → Server services → Client controllers → thin remote layer. "Framework" (Knit vb.) KULLANILMAZ — bağımlılık ve öğrenme maliyeti, bu ölçekte kazanım sağlamaz. Servisler düz ModuleScript + `Main.server.luau`'da açık sıralı `init()`/`start()`.
- **Profil-başına seri yürütme kuralı:** profil state'ini değiştiren tüm işlemler (hangi serviste olursa olsun) `DataService.enqueue(player, fn)` üzerinden tek kuyruktan geçer — cross-service yarışlar (equip↔salvage↔upgrade, T-18) yapısal olarak engellenir.
- **StreamingEnabled kararı 0.1'de verilir ve AÇIK kalır:** tüm world/script kodu ilk günden streaming-safe yazılır (WaitForChild, CollectionService, karakter görsellerinin stream-in'de reapply'ı). 0.4'te yalnızca regresyon ölçülür — sonradan açma kırılganlığı yaşanmaz.
- **RNGShared ↔ RNGEngine eşdeğerlik testi zorunlu:** odds gösterim matematiği client'ta (RNGShared), seçim server'da (RNGEngine) yaşadığından, iki uygulamanın aynı girdide aynı olasılıkları ürettiğini kanıtlayan otomatik test 0.1 DoD'ye dahildir (display ≠ selection sapması sessizce oluşamaz).
- Aşırı soyutlama yasak: bir servis 2'den az tüketiciye sahip bir arayüz katmanı taşıyamaz.
- `--!strict` tüm dosyalarda zorunlu. `_G`/`shared` YASAK (modül referansı ile bağımlılık).
- Development-only araçlar `ServerStorage/DevTools` altında ve `RunService:IsStudio()` korumalı.
- Test edilebilirlik: `RNGEngine`, `RNGShared`, `Validators`, ekonomi matematiği **saf modül** (Instance bağımlılığı yok) yazılır → Studio dışında da akıl yürütülebilir, Studio içinde komutla simüle edilir.

## D4. Mutation Data Pipeline

Tek dosya: `MutationCatalog.luau`. Girdi formatı (Luau tablosu, `--!strict` tipli):

```luau
{
  id = "MUT_CRYSTAL_SKULL",        -- kalıcı, asla değişmez (stable ID)
  displayName = "Crystal Skull",
  rarityId = "EPIC",                -- RarityConfig anahtarı
  weight = 40,                      -- POZITIF TAMSAYI (float yasak, D8)
  slot = "Head",                    -- Head|Torso|Arms|Legs|Aura|FullForm
  incompatibleWith = {},            -- slot dışı özel çakışmalar
  assets = { accessory = 0, texture = 0 },   -- 0 = placeholder (0.6'da dolar)
  hooks = { revealVfx = "reveal_epic", equipSfx = "equip_generic" }, -- 0.6 sunum kancası ID'leri
  zonePools = { "ZONE_LAB" },       -- boş = tüm zone'lar
  setTags = { "SET_CRYSTAL" },
  salvageValue = 120,               -- Shards
  duplicatePolicy = "AutoShards",   -- AutoShards | Keep (limited'lar Keep)
  limited = nil,                    -- { eventId, availableFrom, availableTo } | nil
  releaseVersion = "0.1",
  enabled = true,                   -- kill switch
}
```

- **Server-only alan ayrımı:** katalog client'a replike olur (odds şeffaflığı için weight görünür — gösterilen odds gerçek odds olduğundan bu bilinçli bir karardır). İSTİSNA: `enabled=false` kayıtlar ve `availableFrom > now` olan açılmamış limited kayıtlar client kopyasından FİLTRELENİR (datamining/spoiler önlemi, T-21) — client kopyası server'ın ürettiği filtrelenmiş snapshot'tır. Server-only operasyonel veriler (audit, grant kayıtları) katalogda değil serviste tutulur. `limited.availableFrom/To` birimi: UTC epoch saniye (`os.time`).
- **Yeni mutation ekleme maliyeti: tam 1 dosya** (`MutationCatalog.luau`) + asset'ler (0.6). Kod değişikliği gerektiren ekleme tasarım hatası sayılır.
- **Doğrulama aracı:** `tools/validate_catalog.luau` (Studio komutu / test scripti): duplicate ID, geçersiz rarityId/slot/zone, weight<=0, katman weight-toplamı taşma kontrolü, salvage tutarlılığı, hook ID'lerinin **hook-ID registry'sinde** varlığı. 0.4'te CI-benzeri zorunlu adım. NOT: hook doğrulaması iki katmana ayrılmıştır — (a) **hook-ID kelime hazinesi** (`Shared/HookRegistry.luau`, 0.1'de taslak olarak var; validate_catalog buna bakar), (b) **HookBus runtime API sözleşmesi** (event imzaları/davranış) 0.5'te dondurulur. Böylece 0.1-0.4 doğrulaması gerçek bir kaynağa bağlanır, freeze kapısı yalnızca API davranışını kilitler.
- **FullForm semantiği:** `slot="FullForm"` equip edildiğinde diğer 5 slotun görselleri BASTIRILIR (equipped haritasında korunur, render edilmez); FullForm çıkarılınca slotlar geri görünür. EquipService bu kuralı tek yerde uygular.

## D5. Avatar ve Rig Kararı (ADR-003)

**Karar: R15 + HumanoidDescription; mutasyonlar YIKICI OLMAYAN görsel katman olarak uygulanır.**

- Uygulama araçları (0.1-0.5): Accessory/Attachment'a kaynaklı placeholder part'lar, BodyColors/材erial değişimi, sınırlı `Humanoid` scale değerleri (0.8-1.25 bandı), Aura için karakter köküne bağlı emitter anchor'ı (emitter'ın kendisi 0.6; 0.x'te placeholder tek Part işaretçi).
- **Body part MeshPart replacement 0.1-0.5'te YASAK** — respawn, animasyon uyumluluğu ve layered clothing kırılganlığı nedeniyle. FullForm 0.x'te "tam gövde accessory shell + oyuncu gövdesini şeffaflaştırma" tekniğiyle placeholder; final tekniği 0.6 başında art direction ile birlikte netleşir (karar kapısı ADR-003-R1).
- **Görsel uygulama SERVER-SIDE'dır (0.2'den itibaren):** `EquipService` accessory/BodyColors/scale değişimini server'da karaktere uygular → tüm client'lara otomatik replike olur. Böylece 0.4'ün "diğer oyuncular görür" gereksinimi mimari değişiklik istemez (client-lokal uygulama 0.4'te çöpe gidecekti — feasibility bulgusu). `CharacterVisualController` (client) yalnızca yerel cila yapar: LOD mesafe kapatması, 0.6 reveal sunumu.
- Respawn akışı: `CharacterAdded` → EquipService server verisinden equip setini yeniden uygular; uygulama idempotent (iki kez çağrılırsa tek set).
- Animasyon: standart R15 animasyon seti korunur; mutation'a özel animasyon 0.6 polish kalemi.
- Mobile performans: karakter başına instance bütçesi `05_PERFORMANCE_BUDGET.md`'de.
- Riskler: scale değerlerinin hitbox etkisi (sınırlı bant + test), accessory çakışmaları (slot modeli çakışmayı yapısal engeller).

## D6. Networking ve Server Authority

İlke: **client yalnızca niyet gönderir; server karar verir, doğrular, uygular ve sonucu yayınlar.** RNG tamamen server'da.

Remote sözleşmeleri (tamamı `ReplicatedStorage/Remotes`):

| Remote | Tip/Yön | Payload (client→server) | Doğrulama | Limit |
|---|---|---|---|---|
| `RollRequest` | RE, C→S | `{}` (parametresiz — hile yüzeyi sıfırlanır) | state: roll cooldown bitti mi, storage dolu mu | oyuncu başına aktif 1 istek; cooldown server saatiyle |
| `RollResult` | RE, S→C | `{rollId, mutationId, isNew, shardsGained, effectiveOddsShown}` | — | — |
| `EquipRequest` | RE, C→S | `{mutationId: string, slot: string}` | typeof, katalogda var mı, envanterde var mı, slot uyumu | 5/sn token bucket |
| `SalvageRequest` | RE, C→S | `{mutationId: string}` | sahiplik, duplicatePolicy, equip'liyse red | 5/sn |
| `PurchaseUpgradeRequest` | RE, C→S | `{upgradeId: string}` | ID whitelist, bakiye, seviye tavanı | 3/sn |
| `InspectRequest` | RF, C→S | `{targetUserId: number}` | hedef sunucuda mı | 1/sn + hedef çeşitliliği sınırı (scraping önlemi) |
| `ProfileReady` | RE, S→C | join sonrası TEK SEFERLİK tam state anlık görüntüsü (bakiye, envanter, equipped, seviyeler, collection, pity) | — | oyuncu başına 1 |
| `StateSync` | RE, S→C | tagged payload: `{kind="delta", ...}` — sonraki değişimler delta olarak | — | olay bazlı, ≤4/sn/oyuncu (error mesajları bu sayıma DAHİL DEĞİL) |
| `AnnounceRare` | RE, S→tüm C | `{userName, mutationId}` | — | server üretir |

Kurallar:
- **Payload şeması `Validators.luau`'da tek yerde**; her handler ilk satırda doğrular, geçemeyen istek sessizce düşer + telemetri sayacı artar (`RemoteAbuse` eventi, D10).
- **Replay/duplicate koruması:** roll akışı server'da `rollId` (server üretimi, artan sayaç) ile loglanır; client hiçbir zaman sonuç iddia edemez — sonuç zaten server'dan gelir, bu yüzden nonce'a client tarafında gerek yok. Satın almalarda idempotency anahtarı server'da işlenmiş-receipt kaydı (D7 + 0.5).
- Error response standardı: `StateSync` üzerinden tagged payload `{kind="error", code: string}` — delta ile hata ayrımı şemada açıktır; client string mesaj değil kod alır. Meşru redler (ör. `ROLL_COOLDOWN`, `STORAGE_FULL`) bu kanaldan enumerate edilmiş kodlarla döner; yalnızca şema-dışı/abuse istekleri sessiz düşer.
- `InspectRequest` yanıtı WHITELIST'tir: yalnızca herkese açık gösterim alanları (equipped set, rarest, collection sayısı/puanı, titles). Shards, envanter tamamı, pity, receipts ASLA dönmez.
- Sunucu zaman referansı: duvar-saati gereken sayaçlar (cooldown, daily reset, limited pencereleri) `os.time()`; kısa süre ölçümü `workspace:GetServerTimeNow()`. `os.clock()` CPU zamanıdır ve süre karşılaştırması için KULLANILMAZ. Client zamanına asla güvenilmez.
- Aktif-roll kilidi: `pcall` + garanti serbest bırakma (finally deseni) + 10 sn TTL — hata yolunda oyuncu kalıcı kilitli kalamaz.
- **Profil başına seri yürütme:** envanteri/bakiyeyi değiştiren işlemler (roll, equip, salvage, upgrade, receipt) oyuncu başına TEK komut kuyruğundan geçer; aynı profilde iki mutasyon asla eşzamanlı çalışmaz (T-18'in yapısal önlemi).
- Bot/aşırı kullanım tavanı: GamePass'ten bağımsız, profile bağlı "dakikada maksimum roll" sunucu tavanı (Config'te).

## D7. Persistence

**Öneri (ADR-004): ProfileStore** (loleris; ProfileService'in bakımdaki halefi. MIT lisans, aktif bakım, topluluk kanıtı geniş). Vendor lock-in düşük: veri düz tablo, kütüphane değişse şema taşınır. Alternatif: MemoryStore session lock'lu özel wrapper — ancak session locking, retry ve release edge-case'lerini yeniden icat etmek 0.2'nin bütçesini aşar. **Kurulum bugün YAPILMADI; 0.2 başında sürüm sabitlenip `src/ThirdParty/` altına vendorlanacak.**

Şema v1 (taslak):
```luau
{
  schemaVersion = 1,
  shards = 0,
  luckLevel = 0, rollSpeedLevel = 0, storageLevel = 0,
  inventory = { [mutationId]: { count: number, firstObtainedAt: number } },
  equipped = { Head = "MUT_...", ... },     -- slot -> mutationId
  collection = { [mutationId]: true },       -- görülen her mutation (salvage sonrası da kalır)
  pity = { sinceEpic = 0 },
  daily = { lastResetUtc = 0, progress = {} },
  stats = { totalRolls = 0, rarest = "MUT_..." },
  receipts = { [purchaseIdHash]: true },     -- idempotency (0.5) — BUDANMAZ: Roblox eski pending receipt'i çok sonra yeniden teslim edebilir; kayıtlar minik boolean'dır ve veri bütçesini tehdit etmez
}
```
- **Migration çerçevesi 0.2'de kurulur:** `Migrations[verN] = function(data) ... end`; yükleme sırasında zincirleme; her migration saf ve test fixture'lı (`09_TEST_MASTER_PLAN.md`).
- Session locking: ProfileStore yerleşik. Load fail → oyuncu **read-only mod** bayrağıyla oynar: mutasyon yapan TÜM remote'lar (roll, equip, salvage, upgrade, receipt) reddedilir ve read-only oturumda profile HİÇBİR KOŞULDA save edilmez; veri ASLA boş/default profille ezilmez. Ek koruma: userId başına load-deneme cooldown'u (hızlı çık-gir ile DataStore kotası tüketimine karşı, T-19).
- Autosave: kütüphane periyodiği + kritik anlarda (satın alma, nadir roll) manuel tetik. `PlayerRemoving` + `BindToClose` release.
- Veri boyutu bütçesi: hedef < 100 KB/oyuncu (4 MB limitinin çok altı); envanter `mutationId → count` sözlüğü olduğundan büyüme katalog boyutuyla sınırlı.
- Duplicate reward prevention: grant işlemleri profile yazımıyla aynı transaction bloğunda; announcement/analytics yazım BAŞARISINDAN sonra.
- Corruption recovery: schemaVersion bilinmiyorsa, **`schemaVersion > CURRENT` ise (kod rollback'i sonrası ileri-versiyon profili — migrate ETME, T-23)** veya doğrulama başarısızsa profil karantina anahtarına kopyalanır (`corrupt_<userId>_<ts>`), oyuncu read-only moda alınır, telemetri yakılır. Otomatik "sıfırla ve devam et" YAPILMAZ.

## D8. RNG Matematiği (ADR-005)

- **Model: iki aşamalı, tamamı pozitif tamsayı weight.** (1) Katman seçimi: `RarityConfig`'te her katmanın açık tamsayı `tierWeight`'i vardır; kümülatif aralıktan seçilir. (2) Katman içi seçim: **mutation `weight`'leriyle orantılı** (uniform DEĞİL — mutation weight'i katman içinde anlamlıdır). Efektif olasılık tek formül: `P(m) = P(tier) × weight(m) / Σ weight(katman üyeleri)`; UI'daki `1/N` gösterimi bu değerin tersinden türetilir ve seçimle aynı fonksiyon ailesinden gelir. `validate_catalog` katman üyesi weight toplamlarının taşma sınırını denetler. Sayı güvenliği: Luau double'ının güvenli tamsayı aralığı 2^53'tür ("64-bit" değil); tüm kümülatif toplamlar bu sınırın altında tutulur (validate_catalog kontrolü).
- **Luck: yalnızca katman ağırlıklarına multiplicative** (`tierWeight * luckFactor(tier, luck)`; nadir katmanlar lehine). Float→int dönüşüm kuralı SABİT: çarpım 10^4 ölçek faktörüyle çarpılır, `math.floor` uygulanır, taban 1'e sabitlenir; sonuç tablo önbelleklenir. **Önbellek anahtarı `(luckLevel, zoneId, eventSetId)`'dir** — zone pool katman üyelerini, event modifier ağırlıkları değiştirdiğinden yalnız luck ile anahtarlamak bayat odds üretir. Additive model RED: düşük katmanlarda anlamsız, yüksekte kontrolsüz.
- Modifier sırası SABİT ve dokümante: `base → zone pool filtresi → event modifier → luck → pity override`. Bu sıra `RNGEngine` başında sabit olarak yazılır; UI'daki effective odds aynı zincirden hesaplanır.
- Pity (0.5): sayaç eşiği aşınca bir sonraki seçim "Epic+ alt tablosundan" yapılır; sayaç sıfırlanır; oyuncuya görünür.
- Seed: `Random.new()` server başlangıcında bir kez (varsayılan entropi); oyuncu-başına RNG durumu YOK (tahmin yüzeyini küçültür). Deterministic test için `RNGEngine.new(seed)` yapıcısı — üretimde seed parametresi kullanılmaz.
- Exploit yüzeyi: client hiçbir RNG girdisi göndermez (D6, `RollRequest` parametresiz); tek yüzey istek frekansı → rate limit.
- **Distribution simulation:** `tools/rng_simulation.luau` — 10^6 çekiliş, katman başına beklenen/gözlenen frekans, tolerans: |gözlenen-beklenen|/beklenen < %2 (Epic altı) / uygun geniş aralık (ultra-nadir için Poisson aralığı). 0.1 Definition of Done'a dahil.
- **Audit log:** her roll `{ts, userId, rollId, mutationId, luckLevel, zone, pityTriggered}` halinde server'da SINIRLI ring buffer'a (son 5000 kayıt — 0.3 öncesi bellek büyümesi engellenir); 0.3'te AnalyticsService'e akar.

## D9. Economy

- Tek soft currency: **Shards**. Kaynaklar: her roll küçük sabit gelir, duplicate salvage (katman bazlı `salvageValue`), daily objective. Sink'ler: Luck/RollSpeed/Storage yükseltmeleri (artan maliyet eğrisi), ileride kozmetik/loadout.
- Duplicate handling: `duplicatePolicy=AutoShards` olan mutation'larda 2. kopya otomatik Shards'a döner (envanter şişmez); `Keep` (limited) kopyalar sayaçla saklanır.
- Crafting/potion üretimi: 0.x kapsamı dışı (C3). Potion eklenirse üretim maliyeti Shards sink'i olarak tasarlanacak.
- Inflation kontrolü: tüm kaynak/sink katsayıları `Config.luau`'da tek tabloda; 0.3 DoD'si "kaynak-sink bilançosu simülasyonu" içerir (ör. 1 saatlik ortalama oturum net Shards akışı hedef bandı).
- Economy rollback gereksinimi: exploit tespitinde oyuncu-başına düzeltme için audit log yeterli granülerlikte (rollId bazlı). Sunucu-geneli rollback (DataStore versioning) prosedürü `04_SECURITY_THREAT_MODEL.md` T-06'da.
- Trading yok (C3) → dupe yüzeyi kapalı.

## D10. Analytics ve Canlı Operasyon

Araç kararı: **Roblox AnalyticsService (yerleşik) + kendi yapısal event'lerimiz** (custom event). Üçüncü taraf HTTP analytics 0.x'te YOK (HttpEnabled=false kalabilir; ayrıca privacy yüzeyi açılmaz).

Event sözlüğü (ad → payload → hacim önlemi):

| Event | Payload | Not |
|---|---|---|
| `ftue_step` | `{step: string}` | spawn/first_roll_zone/first_roll/first_equip — funnel |
| `roll_performed` | `{rarityId, isNew, zone, luckLevel, pity}` | mutationId DEĞİL rarityId (kardinalite/hacim kontrolü); nadir roll'larda mutationId eklenir |
| `rare_pull` | `{mutationId, rollsSinceEpic}` | Epic+ |
| `equip_changed` | `{slot, rarityId}` | |
| `salvage` | `{rarityId, shards}` | |
| `upgrade_purchased` | `{upgradeId, newLevel, shardsSpent}` | |
| `inventory_full` | `{storageLevel}` | progression bottleneck sinyali |
| `session_summary` | `{lengthSec, rolls, shardsNet}` | PlayerRemoving'de tek event |
| `data_load_result` | `{ok: boolean, retries, readOnly}` | veri sağlığı |
| `remote_abuse` | `{remoteName, reason}` | eşik aşımında örneklenmiş (oyuncu başına dakikada ≤1) |
| `error_boundary` | `{system, code}` | pcall yakalamaları |

- Privacy: payload'larda kullanıcı girdisi/serbest metin YOK; userId Roblox'un kendi altyapısında zaten mevcut, ekstra kimlik verisi gönderilmez.
- Volume: yüksek frekanslı event'ler (roll) alan sayısı küçük tutulur; `remote_abuse` örneklenir.
- Retention/monetization conversion: Roblox'un yerleşik cohort/funnel panelleri kullanılır; hedef değerler alpha verisi sonrası (`02` son bölüm).
- Canlı operasyon: `enabled=false` katalog kill-switch'i + `Config.FeatureFlags` (roll kapatma, announce kapatma) — acil müdahale publish gerektirir (0.x'te uzaktan konfig yok; post-launch değerlendirme).
