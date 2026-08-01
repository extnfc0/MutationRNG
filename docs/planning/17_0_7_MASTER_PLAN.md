# 17. 0.7 Master Plan — Corridor Progression, Zone Unlocks, Upgrades, Potions

Statü: **KULLANICI ONAYI ALINDI (2026-08-01, ŞARTLI)** — MRNG-075-079 paketi (docs/planning/
17-22) aşağıdaki şartlarla onaylandı, detaylar ilgili belgelerde:
- **MRNG-075:** onay (koşulsuz).
- **MRNG-076** (`22`): Seçenek B onaylı + kilitli-zone geri bildirim şablonu BAĞLAYICI (§6a) —
  sessiz fayda-bloklaması YASAK.
- **MRNG-077** (`18`): formül yapısı+additive-cap onaylı; **100 roll/TOTAL_HARD_CAP=0.55/
  ZONE_CAP=0.12/Shard Gain cap=0.45 GEÇİCİ** — MRNG-080 motor-içi doğrulaması olmadan
  kesinleşmez; §13a'ya cap'e-ulaşma-süresi hesabı eklendi.
- **MRNG-078** (`19`): Seçenek A onaylı + downgrade'de 4 yeni alanın SİLİNMEMESİ ŞARTI + yeni
  roll-forward fixture senaryosu (§5 madde 7).
- **MRNG-079** (`20`): 3 yeni RemoteEvent onaylı; PotionActivate rate limit **5/10sn→2/10sn**
  DEĞİŞTİRİLDİ; ZoneUnlockClaimRequest/PotionActivateRequest için idempotency ŞARTI eklendi.

Bu belge implementasyon YETKİSİ VERMEZ — yalnız Faz B tasarım detaylandırmasının çıktısıdır
(`docs/planning/16_0_7_PROGRESSION_EXPANSION_PROPOSAL.md` Faz B). Hiçbir `src/` dosyası,
`Place1.rbxl`, şema, ekonomi değeri, remote veya hook bu belgeyle DEĞİŞTİRİLMEDİ. MRNG-080
implementasyonu bu onayla başlayabilir (kullanıcı ayrıca "MRNG-080'e geçmeye hazır" bildirimini
bekliyor — kendiliğinden başlanmaz).

Kaynak: bu plan tamamen gerçek koddan türetildi (dosya/satır referanslarıyla) — icat edilmiş
varsayım yok. Okunan dosyalar: `16_0_7_PROGRESSION_EXPANSION_PROPOSAL.md`, `CURRENT_STATE.json`,
`0.6_COMPLETION.md`, `0.9_FINAL_REVISION_BACKLOG.md`, `HOOK_CONTRACT.md`+`HookRegistry.luau`,
`EconomyConfig.luau`, `ProgressionService.luau`, `LuckMath.luau`, `RNGEngine.luau`, `RNGShared.luau`,
`ZoneConfig.luau`, `ZoneService.luau`, `Types.luau`, `Migrations.luau`, `DataService.luau`
(quarantine mantığı), `Validators.luau`, `MonetizationService.luau` (ProcessReceipt deseni),
`FeatureFlags.luau`, `Main.server.luau`.

## Kritik düzeltme — şema versiyon numarası

Repo'da doğrulanan gerçek durum: `Migrations.CURRENT_VERSION = 2`
(`src/ServerScriptService/Server/Services/Migrations.luau:15`), ve git log bu dosyaya
`f8c9ba8`'den (MRNG-050, v1→v2) sonra hiç dokunulmadığını doğruluyor. v1→v2 migration zaten
pity+receipts için yapıldı (0.5, MRNG-050/051). **Bu planda ve `19_0_7_SCHEMA_V3_SPEC.md`'de
gerçek migration adımı v2→v3'tür.** Bir önceki oturumun taslağı dosyayı geçici olarak
"V5_SPEC" adıyla bırakmıştı (deliverable-adı sabit tutma girişimi); bu oturumda kullanıcı
kararıyla dosya git-farkındalıklı olarak `19_0_7_SCHEMA_V3_SPEC.md`'ye taşındı — hem ad hem
içerik artık gerçek sürüm numarasıyla (v2→v3) tutarlı. CLAUDE.md çelişki önceliği:
repo-doğrulanan gerçek durum > varsayılan sürüm numarası. Bu, `16_0_7_PROGRESSION_EXPANSION_
PROPOSAL.md`'nin kendisinin de daha önce yaptığı bir düzeltmeyle aynı disiplin (proposal'da
"v3→v4" varsayımı da "v1→v2" olarak düzeltilmişti; bu oturumda proposal'ın kalan "v4→v5"
referansları da aynı şekilde v2→v3'e düzeltildi).

## Değişmeyen temel — 0.6 korunuyor

Mevcut rotunda (Ana Kavşak) ve Ember Grove world geometrisi/ışığı SİLİNMEZ/yeniden inşa edilmez —
yalnız üzerine EKLENİR (mevcut `ZoneBridge` tekniğinin devamı). `Place1.rbxl` (canonical, sha256
`cb3c8aee...79ab6b`) 0.7 planlaması sırasında DOKUNULMAZ. Tüm 0.6 hook/remote/schema/economy
sözleşmeleri MRNG-088'e kadar DEĞİŞMEZ durumda kalır.

## Mimari temel bulgular (0.7 tasarımını doğrudan şekillendiren)

1. **RNG pipeline** (`RNGEngine.luau:126-140`): `roll(luckLevel, zoneId, pityActive)` sabit sıra
   izler: `[pity override] veya [base+luck selectTier]` → `[zone pool filtresi selectMutationInTier
   içinde]`. **Zone şu an rarity olasılığını HİÇ etkilemiyor** — yalnız katman İÇİNDEKİ mutasyon
   havuzunu daraltıyor (`filterListForZone`, satır 68-88). Zone-luck bonusu eklemek için
   `selectTier`'a giden luck değerinin GENİŞLETİLMESİ gerekir (bkz. MRNG-082).
2. **LuckMath** (`LuckMath.luau:23-35`): `computeForLevel(luckLevel)` formülü `rankBonus = (rank-1)
   * LUCK_BONUS_PER_LEVEL * luckLevel` — bu **DOĞRUSAL**, azalan-getiri DEĞİL (yalnız Luck
   upgrade'inin kendi `maxLevel=20` tavanı örtük bir üst sınır sağlıyor). Proposal'ın §4'teki "zone
   bonusları mevcut LuckMath deseniyle azalan-getiri kullanmalı" ifadesi bu yüzden YANLIŞ bir
   varsayıma dayanıyordu — mevcut desen azalan-getiri DEĞİL. Zone-bonus formülü YENİ, gerçekten
   azalan-getirili+sert-tavanlı bir terim olarak tasarlanmalı (bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md`).
3. **Gösterilen=gerçek odds paritesi**: `RNGShared.getTierProbability`/`getAllOdds`
   (`RNGShared.luau:21-26`) AYNI `LuckMath.getAdjustedTiers(luckLevel)` fonksiyonunu çağırır. Zone/
   potion bonusu eklenince, client tarafının (Upgrade panel Odds listesi) da AYNI birleşik-luck
   değerini hesaplaması gerekir — bu, client'ın kendi zone/potion durumunu bilmesini gerektirir
   (şu an zone tamamen server-internal, `ZoneService.getPlayerZone` client'a hiç açılmıyor).
4. **Zone tespiti** (`ZoneService.luau`): tamamen pozisyon-bazlı, kalıcılık YOK, kilit kavramı YOK.
   Bugün fiziksel olarak Ember Grove kutusuna giren HERKES o zonun mutasyon havuzunu kullanır. Yeni
   zone-kilit sistemi bu tespitin ÜZERİNE bir yetki katmanı ekler (bkz. MRNG-081).
5. **Schema additive-vs-migration ayrımı** (`Types.luau` yorumları): `equipped`/`shards`/`daily`
   gibi alanlar ProfileStore `Reconcile()` ile OTOMATİK dolduruldu (schemaVersion artışı
   gerekmedi); yalnız `pity`+`receipts` gerçek v1→v2 migration'ı tetikledi (kullanıcı talimatı:
   "additive-Reconcile kısayolu kullanılmasın"). 0.7 alanları (`unlockedZones`/`potionInventory`/
   `activePotions`) için AYNI disiplin (gerçek migration adımı) izlenecek — bkz. schema spec.
6. **ProcessReceipt idempotency** (`MonetizationService.luau`): yalnız Developer Product satın
   alımları için — `receipts` alanı BAŞKA hiçbir kaynak için kullanılamaz (proposal §8 bağlayıcı
   düzeltmesi). Potion kaynakları (daily/objective/drop) kendi ayrı idempotency alanını/mantığını
   gerektirir (bkz. MRNG-085).
7. **FeatureFlags.AUTO_ROLL_ENABLED = false** (yapısal — flag kapalıyken hiçbir remote bile
   oluşmuyor, `AutoRollService.luau`). "Auto-Roll Eligibility" upgrade track'i bu flag AÇILMADAN
   anlamsız — 0.7 kapsamında YALNIZ track'in EKONOMİK iskeleti (maliyet eğrisi) tasarlanır, gerçek
   auto-roll davranışı flag ayrı onaylanana kadar UYGULANMAZ.

## Task-ID doğrulaması

`grep -rn "MRNG-07[5-9]|MRNG-08[0-9]"` tüm repo'da (kod+docs) ÇALIŞTIRILDI — **çakışma YOK**.
MRNG-075 ile MRNG-089 arası tamamen boş. Kullanıcının önerdiği numaralandırma AYNEN kullanıldı.

## Görev Listesi

### Tasarım ve güvenlik kapıları

#### MRNG-075 — 0.7 Design Freeze and Dependency Audit
- **Amaç:** Bu 5(+1) planlama belgesinin (17-22) tutarlılığını kilitlemek, gerçek bağımlılık
  grafiğini doğrulamak, Faz B onay kapısını resmileştirmek.
- **Bağımlılık:** Yok (ilk görev).
- **Etkilenen:** Yalnız `docs/planning/17-22_*.md` + `docs/state/CURRENT_STATE.json`.
- **Kabul kriteri:** Kullanıcı bu belgeleri + "İlk kullanıcı kararları" bölümünü onaylar; onay
  `CURRENT_STATE.json`'a kaydedilir.
- **Otomatik test:** Yok (salt planlama).
- **Manuel test:** Kullanıcı doküman incelemesi.
- **Risk kapısı:** Onay olmadan MRNG-076+ BAŞLAMAZ.
- **Durdurma koşulu:** Kullanıcı kapsamda değişiklik isterse bu belgeler güncellenir, yeniden
  onaya sunulur.
- **DURUM (2026-07-22, TAMAMLANDI — kullanıcı onayı bekliyor):** Bağımlılık denetimi gerçek
  kaynak dosyalar okunarak yapıldı — `LuckMath.luau` (doğrusal formül doğrulandı), `ZoneConfig.
  luau`/`ZoneService.luau` (2 zone, XZ-kutu tespiti, kalıcılık YOK — doğrulandı), `EconomyConfig.
  luau`/`ProgressionService.luau` (mevcut 3 track + `LEVEL_FIELD_BY_UPGRADE` deseni doğrulandı),
  `RNGEngine.luau`/`RNGShared.luau` (AYNI `LuckMath.getAdjustedTiers` kaynağından beslendiği
  satır-satır doğrulandı — ADR-005 paritesi zaten yapısal olarak garanti), `RarityConfig.luau`
  (5 katman, toplam ağırlık 10000, taban oranlar 60/28/9/2.5/0.5), `PityConfig.luau` (eşik=50,
  garanti=EPIC), `HookRegistry.luau` (CONTRACT_VERSION=1, `ZONE_ENTER/EXIT_TRANSITION` zaten
  rezerve), `Config.luau` (ROLL_COOLDOWN_SECONDS=2). **Gizli bağımlılık bulunmadı** — mimari
  bulgular (yukarıdaki liste) bu okumalarla BİREBİR teyit edildi, MRNG-076-089'u geçersiz kılacak
  hiçbir çelişki YOK. MRNG-076 (§22), MRNG-077 (§18 §9-15), MRNG-078 (§19), MRNG-079 (§20)
  tamamlandı. **DURUM GÜNCELLEMESİ (2026-08-01): kullanıcı onayı ALINDI — ŞARTLI (üstteki Statü
  bölümüne bkz.).** MRNG-080 bu onayla başlayabilir; otomatik başlatılmadı, kullanıcının ayrı
  "hazırım" bildirimi bekleniyor.
- **Kapsam dışı:** Hiçbir kod/world/schema değişikliği.

#### MRNG-076 — Corridor World and Zone Sequence Specification
- **Amaç:** Future Zone A/B (ve olası C+) için isim/tema/tam kilit-eşiği-ADAYI/mutasyon ailesi
  tasarım dokümanı (ayrı bir alt-belge, `docs/planning/22_0_7_ZONE_SEQUENCE_SPEC.md` — bu görev
  tarafından MRNG-076 içinde üretilir, 17-21 listesine dahil değildi çünkü kullanıcı yalnız 5
  belge istedi; MRNG-076 çalışırken gerekirse ek alt-belge önerilecek, ŞİMDİ YAZILMAZ).
- **Bağımlılık:** MRNG-075 onayı.
- **Etkilenen:** Yalnız planlama dokümanı + `world-builder`/`lighting-director` için ön-tasarım
  notu (henüz Studio'ya DOKUNULMAZ).
- **Kabul kriteri:** Her yeni zone için: isim, tema, ZoneConfig-uyumlu `enabledMutationIds` aday
  listesi, corridor bağlantı noktası (mevcut `ZoneBridge` deseninin devamı), kilit-eşiği ADAYLARI
  (kesin sayı MRNG-077'yi bekler).
- **Otomatik test:** Yok.
- **Manuel test:** Kullanıcı tasarım incelemesi + art-director/world-builder feasibility yorumu
  (yalnız salt-okunur yorum, ÜRETİM YOK — 0.6 sonrası görsel agent kilidi açık ama bu görev
  ÜRETİM AŞAMASI DEĞİL).
- **Risk kapısı:** Zone teması Art Direction Bible §15/§16 diliyle çelişirse DURULUR.
- **Kapsam dışı:** Gerçek geometri/ışık üretimi (bu MRNG-083'e kadar ertelenir).

#### MRNG-077 — Economy Simulation and Balance Gate
- **Amaç:** `18_0_7_ECONOMY_REVIEW_SPEC.md`'nin STRUKTÜREL formülünü gerçek sayılarla doldurmak —
  zone-luck azalan-getiri katsayısı+tavanı, yeni Upgrade track maliyet eğrileri, potion
  güç/süre değerleri, hangi track'lerin 0.7'de GÜVENLİ olduğu kararı.
- **Bağımlılık:** MRNG-075, MRNG-076 (zone sayısı/sırası formülü etkiler).
- **Etkilenen:** Yalnız `tools/economy_sim.luau`'ya YENİ senaryolar (MEVCUT economy_sim
  ALTYAPISI kullanılır, yeniden yazılmaz) + planlama belgesi.
- **Kabul kriteri:** Her aday formül için simülasyon raporu (1 saatlik/1 günlük/1 haftalık oyuncu
  senaryosu, MEVCUT `tools/economy_sim.luau` MRNG-036 deseniyle TUTARLI); Shard Gain track'inin
  kendi-kendini-büyütme riski SAYISAL olarak değerlendirilir (güvenliyse dahil edilir, değilse
  ERTELENİR — karar burada verilir, MRNG-084'te değil).
- **Otomatik test:** Simülasyon script'i (deterministik seed, `RNGEngine.new(seed)` deseni).
- **Manuel test:** Kullanıcı balance-bandı onayı.
- **Risk kapısı:** **Ekonomi enflasyonu riski YÜKSEK** (proposal §10) — bu görev geçmeden HİÇBİR
  sayı finalize edilmez, MRNG-080+ başlamaz.
- **Kapsam dışı:** Gerçek kod implementasyonu.

#### MRNG-078 — Profile Schema v3 Audit and Migration Plan
- **Amaç:** `19_0_7_SCHEMA_V3_SPEC.md`'nin (v2→v3 migration) alan listesini/migration
  adımını/fixture planını FİNALİZE etmek. Seçenek A (flat-field, `progression` altında
  `shardGainLevel`/`potionDurationLevel`/`potionStrengthLevel`) kullanıcı tarafından ONAYLANDI.
- **Bağımlılık:** MRNG-075, MRNG-077 (yeni Upgrade track'lerin şemaya sığıp sığmadığı ekonomi
  kararına bağlı).
- **Etkilenen:** Yalnız planlama belgesi (gerçek `Types.luau`/`Migrations.luau` DEĞİŞİKLİĞİ
  MRNG-080'e kadar YAPILMAZ).
- **Kabul kriteri:** `unlockedZones`/`potionInventory`/`activePotions` alan şekilleri TAM
  tanımlı; yeni Upgrade track'lerin MEVCUT `progression` tablosuna mı yoksa AYRI bir alana mı
  gireceği karara bağlanır; migration step (steps[2] = v2→v3) TASLAK olarak yazılır (kod DEĞİL,
  spec).
- **Otomatik test:** Yok (bu aşamada).
- **Manuel test:** Kullanıcı şema incelemesi.
- **Risk kapısı:** **DataStore/şema riski YÜKSEK** (proposal §10, CLAUDE.md güvenlik istisnası —
  kısayol YOK). Bu görev onaylanmadan MRNG-080 BAŞLAMAZ.
- **Kapsam dışı:** Gerçek migration kodu.

#### MRNG-079 — Security, Remote, Validator, and Threat-Model Plan
- **Amaç:** `20_0_7_SECURITY_AND_REMOTE_SPEC.md`'yi finalize etmek — her yeni remote için T-24+
  threat-model satırı + Validators şema taslağı + fuzz senaryosu listesi (CLAUDE.md: "yeni remote
  = threat model satırı + Validators şeması + fuzz testi, üçü olmadan merge edilmez").
- **Bağımlılık:** MRNG-076 (zone remote'ları), MRNG-078 (schema alanları remote payload şeklini
  etkiler).
- **Etkilenen:** Yalnız planlama belgesi.
- **Kabul kriteri:** Her yeni remote (bkz. spec) için threat-model satırı + Validator imza taslağı
  + rate-limit/idempotency stratejisi TAM tanımlı.
- **Otomatik test:** Yok (bu aşamada).
- **Manuel test:** Kullanıcı güvenlik incelemesi.
- **Risk kapısı:** Threat-model satırı eksik bir remote asla MRNG-087'ye geçmez.
- **Kapsam dışı:** Gerçek remote/Validator kodu.

### Çekirdek implementasyon (Faz B onayından SONRA, her biri ayrı checkpoint)

#### MRNG-080 — Schema v2→v3 Migration and Fixtures
- **Amaç:** Gerçek `Types.luau` alan eklemesi + `Migrations.luau` steps[2] + fixture testleri.
- **Bağımlılık:** MRNG-078 onayı.
- **Etkilenen:** `src/ReplicatedStorage/Shared/Types.luau`, `src/ServerScriptService/Server/
  Services/Migrations.luau`, yeni fixture test dosyası (`tools/` altında, MEVCUT fixture
  deseniyle tutarlı).
- **Kabul kriteri (proposal §8a'dan, BAĞLAYICI):** gerçekçi v2→v3 fixture, zaten-v3 profil,
  idempotent ikinci çalıştırma, bozuk/eksik opsiyonel alan, envanter/koleksiyon/Shards/upgrade/
  pity/daily/receipts/timestamp'lerin KORUNMASI, rollback dokümantasyonu. **EK ŞARTLAR
  (2026-08-01 onayından):** (1) downgrade→upgrade roll-forward fixture'ı da PASS etmeli
  (`19_0_7_SCHEMA_V3_SPEC.md` §5 madde 7 — 4 yeni alan downgrade'de silinmemeli); (2)
  `18_0_7_ECONOMY_REVIEW_SPEC.md`'deki GEÇİCİ sabitler (100 roll, `TOTAL_HARD_CAP=0.55`,
  `ZONE_CAP=0.12`, Shard Gain `cap=0.45` vb.) gerçek Studio/RNGEngine ile yeniden hesaplanıp
  Node-mirror sonuçlarıyla eşleştiği kanıtlanmadan `EconomyConfig.luau`'ya YAZILAMAZ.
- **Otomatik test:** Fixture test paketi (MRNG-050/051'in v1→v2 testleriyle AYNI disiplin).
- **Manuel test:** Gerçek profil ile Studio'da migration çalıştırma + DataService quarantine
  davranışı doğrulaması (schemaVersion>CURRENT senaryosu dahil).
- **Risk kapısı:** **Güvenlik istisnası** — kısayol YOK, gerçek migration zorunlu.
- **Rollback:** `Migrations.CURRENT_VERSION` geri alınırsa yeni alanlar `nil` kalır — okuyan
  kodun (MRNG-081+) bunu HER YERDE `nil`-güvenli ele alması ZORUNLU (bu görev bunu dokümante eder).
- **Kapsam dışı:** Gerçek DataStore'a yazım (Studio test profili/mock ile sınanır, CLAUDE.md:
  "test amaçlı bile gerçek DataStore'a plan dışı veri yazılmaz").

#### MRNG-081 — Zone Unlock and Persistent Progression Service
- **Amaç:** Yeni `ZoneProgressionService.luau` — `unlockedZones` alanını okur/yazar, zone-kilit
  koşullarını (MRNG-077 kesin sayılarıyla) değerlendirir, kalıcı unlock işlemini yapar.
- **Bağımlılık:** MRNG-080 (şema), MRNG-077 (eşik sayıları), MRNG-079 (remote tasarımı).
- **Etkilenen:** Yeni servis dosyası, `Main.server.luau` (init/start sırasına ekleme), mevcut
  `ZoneService.luau`'ya YETKİ KONTROLÜ entegrasyonu (fiziksel giriş + unlock durumu birlikte
  değerlendirilir — bkz. spec).
- **Kabul kriteri:** Zone kilidi KALICI (bir kez açılan asla kilitlenmez); Robux VARSAYILAN yol
  DEĞİL; ilerleme roll/discover/shards/luck event'lerinden TÜRETİLİR (yeni bir "grinding
  currency" icat edilmez, MEVCUT event'ler okunur).
- **Otomatik test:** Birim test (eşik hesaplama), entegrasyon test (unlock→kalıcılık→rejoin).
- **Manuel test:** Gerçek oyuncu akışı — eşiğe ulaşana kadar roll, unlock tetiklenmesi, rejoin
  sonrası kilidin AÇIK kalması.
- **Risk kapısı:** **Çekirdek gameplay akışı riski** — güvenlik istisnası kapsamına girer,
  onaysız implement EDİLMEZ.
- **Kapsam dışı:** Zone-luck RNG entegrasyonu (MRNG-082'de), fiziksel zone geometrisi (MRNG-083'te).

#### MRNG-082 — Zone Luck Integration with Displayed-Odds Parity
- **Amaç:** Zone-bonus'u TEK, denetlenebilir pipeline'a (mimari bulgu #2/#3) entegre etmek —
  `LuckMath`'e (veya yeni bir `EffectiveLuckMath` shared modülüne) azalan-getirili+sert-tavanlı
  zone terimi eklemek, `RNGEngine.roll` VE `RNGShared.getAllOdds`'un AYNI birleşik değeri
  kullanmasını garanti etmek.
- **Bağımlılık:** MRNG-081 (zone unlock durumu), MRNG-077 (formül katsayıları).
- **Etkilenen:** `LuckMath.luau` (veya yeni shared modül), `RNGEngine.luau` (selectTier çağrı
  imzası), `RNGShared.luau` (getAllOdds çağrı imzası), client'ın mevcut zone'u bilmesi için YENİ
  bir state-sync alanı (StateSync payload'ına zoneId eklenmesi — bu YENİ bir remote DEĞİL,
  MEVCUT StateSync'in payload'ı genişletiliyor, ama yine de threat-model gözden geçirmesi
  gerekir çünkü client artık kendi zone'unu görüyor).
- **Kabul kriteri:** ADR-005 — gösterilen odds HER ZAMAN gerçek odds ile birebir eşleşir (zone
  bonusu dahil); zone/potion/upgrade/pity etkileri SAF ÇARPIMSAL BİRLEŞMEZ (additive+cap);
  luckLevel=0 + zone-bonus=0 + potion-bonus=0 durumunda mevcut 0.6 davranışıyla BİREBİR aynı
  sonuç (regresyon-sıfır garantisi).
- **Otomatik test:** Property-test (her luck/zone/potion kombinasyonunda display==selection);
  MRNG-054/055 tarzı güvenlik+leak regresyonunun bir alt-kümesi.
- **Manuel test:** Upgrade panelindeki Odds listesinin zone değiştikçe GERÇEK ZAMANLI güncellenmesi.
- **Risk kapısı:** **RNG/gösterilen-odds riski** — güvenlik istisnası, kısayol YOK.
- **Kapsam dışı:** Potion-luck'ın kendisi (MRNG-086'da entegre olur, burada yalnız PIPELINE'IN
  potion terimini kabul edecek ŞEKİLDE tasarlanması yeterli).

#### MRNG-083 — Corridor World Expansion and Zone Gates
- **Amaç:** MRNG-076'da tasarlanan yeni zone geometrisi/ışığı — `world-builder`/`lighting-director`
  ile ÜRETİM (0.6 sonrası görsel agent kilidi açık). Mevcut rotunda/Ember Grove'a DOKUNULMAZ,
  yalnız EKLEME (mevcut `ZoneBridge` deseni).
- **Bağımlılık:** MRNG-076 (tasarım), MRNG-081 (kilit mantığı — fiziksel giriş kısıtlaması için).
- **Etkilenen:** Yalnız Studio dünyası (`Place1_0.7_dev.rbxl` AYRI çalışma kopyasında — proposal
  §2 stratejisi, canonical `Place1.rbxl` DOĞRUDAN değişmez).
- **Kabul kriteri:** Yeni zone'lar mevcut kamera noktaları/Specimen Ring/Facet Seam dilini takip
  eder; kilitli zone'a fiziksel giriş ya engellenir (görünmez duvar/ışık bariyeri) ya da girilse
  bile roll/luck faydası sağlamaz (server-authoritative, §MRNG-081 ile tutarlı).
- **Otomatik test:** Yapısal doğrulama (parça sayısı, isim/konum, MEVCUT ZoneBridge disiplinini
  izleyen).
- **Manuel test:** Cold-reopen + screen_capture (MRNG-073 disiplini).
- **Risk kapısı:** **Zone progression mimarisi** — güvenlik istisnası, dünya değişikliği yalnız
  ayrı çalışma kopyasında, kullanıcı incelemesi olmadan canonical'a YANSITILMAZ.
- **Kapsam dışı:** Mevcut rotunda/Ember Grove'un yeniden yapımı.

#### MRNG-084 — New Upgrade Tracks
- **Amaç:** 0.7 için onaylı YALNIZ 3 track'in (kullanıcı kararı, 2026-07-22: Shard Gain, Potion
  Duration, Potion Strength) — MRNG-077'nin GÜVENLİ bulması koşuluyla — gerçek implementasyonu.
  **Auto-Roll Eligibility ve Zone Progression Support 0.7 KAPSAMI DIŞINDA ERTELENDİ** (ayrı ürün
  kararı gerekiyor — Auto-Roll `FeatureFlags.AUTO_ROLL_ENABLED` ayrı onay bekliyor, Zone
  Progression Support kalıcı zone-kilit felsefesini trivialize etme riski taşıyor). Bu ikisi
  için 0.7'de EKONOMİK İSKELET DAHİL hiçbir tasarım/implementasyon işi yapılmaz — yalnız
  gelecek-planlama notu olarak tutulur (bkz. "Sürüm disiplini" bölümü).
- **Bağımlılık:** MRNG-077 (hangi track'ler güvenli), MRNG-080 (şema — yeni track'ler mevcut
  `progression` tablosuna mı ayrı bir yapıya mı gireceği kararı zaten MRNG-078'de verildi).
- **Etkilenen:** `EconomyConfig.UPGRADES` (yeni track girdileri — MEVCUT Luck/RollSpeed/Storage
  DOKUNULMAZ), `ProgressionService.luau` (`LEVEL_FIELD_BY_UPGRADE` genişlemesi), UI (Upgrade
  panelindeki kilitli-kart yer tutucularının gerçek karta dönüşmesi).
- **Kabul kriteri:** Her yeni track MEVCUT `costForLevel` formül desenini takip eder; Shard Gain
  (eğer dahilse) kendi-kendini-büyütme riskine karşı MRNG-077'nin belirlediği sert tavanı taşır.
- **Otomatik test:** MEVCUT `DevTools.testUpgradeCeilingAndBalance` deseninin yeni track'lere
  uygulanması (tavan/yetersiz-bakiye red testleri).
- **Manuel test:** Gerçek satın alma akışı, panel görünümü.
- **Risk kapısı:** **Ekonomi dengesi** — güvenlik istisnası, MRNG-077 onayı olmadan hiçbir sayı
  değişmez.
- **Kapsam dışı:** Auto-Roll'un GERÇEK davranışı (flag ayrı onay gerektirir).

#### MRNG-085 — Potion Inventory and Grant Pipeline
- **Amaç:** `potionInventory` alanına server-yetkili verilme (grant) — daily reward/objective
  kaynaklarından, HER kaynağın kendi anti-exploit/tekrar-önleme mekanizmasıyla (ProcessReceipt
  deseni YALNIZ Developer Product'lar için kalır, proposal §8 bağlayıcı düzeltmesi).
- **Bağımlılık:** MRNG-080 (şema), MRNG-077 (potion kategorileri/değerleri).
- **Etkilenen:** Yeni `PotionService.luau` (grant tarafı), `DailyService.luau` (ödül türü olarak
  potion desteği — MEVCUT `rewardShards` deseninin yanına, DEĞİŞTİRMEDEN), gerekirse yeni bir
  "objective milestone" kaynağı (MRNG-076/077'nin belirlediği kadar).
- **Kabul kriteri:** Her grant kaynağı kendi idempotency anahtarını kullanır (ör.
  `dailyPotionGrant:{utcDay}`); `receipts` alanına DOKUNULMAZ; grant sunucu-yetkili, client
  yalnız SONUCU görür.
- **Otomatik test:** Çift-grant race testi (MEVCUT `testDoubleSalvage` deseninin potion'a
  uyarlanmış hali).
- **Manuel test:** Gerçek daily-reward-ile-potion akışı.
- **Risk kapısı:** **Ekonomi/duplication riski** — güvenlik istisnası.
- **Kapsam dışı:** Aktivasyon/süre/rejoin mantığı (MRNG-086'da).

#### MRNG-086 — Potion Activation, Timers, Rejoin, and Stacking
- **Amaç:** `activePotions` yönetimi — aktivasyon remote'u, sunucu-üretimli `expiresAt`, aynı-tip
  süre-uzatma (güç ÇARPMAZ), farklı-tip eşzamanlı aktiflik, offline-devam-eden zamanlayıcı,
  rejoin'de hayatta kalma.
- **Bağımlılık:** MRNG-085 (envanter), MRNG-082 (RNG pipeline'ın potion terimini kabul etmesi),
  MRNG-079 (remote tasarımı).
- **Etkilenen:** `PotionService.luau` (aktivasyon tarafı), `RollService.luau`/`EconomyService.luau`
  (aktif potion etkilerinin OKUNMASI — Roll Speed potion `Config.ROLL_COOLDOWN_SECONDS`'ı,
  Shard Gain potion `SALVAGE_VALUE_BY_RARITY` çarpanını etkiler; DEĞİŞTİRME değil OKUMA), UI
  (aktif potion süre göstergesi).
- **Kabul kriteri (proposal §8'den, BAĞLAYICI):** aynı tip süre uzatır güç çarpmaz, uzatmanın
  yapılandırılabilir üst sınırı var, farklı tipler eşzamanlı aktif olabilir, zamanlayıcı
  server-`expiresAt` kullanır, offline'da DURMAZ, rejoin'de HAYATTA KALIR, tüm etkin odds'lar
  her zaman görünür+doğru kalır.
- **Otomatik test:** Zamanlayıcı fixture (aktivasyon→süre-doluş→rejoin-ortasında senaryoları).
- **Manuel test:** Gerçek aktivasyon + rejoin + süre-doluşu gözlemi.
- **Risk kapısı:** **RNG/odds + core gameplay riski** — güvenlik istisnası.
- **Kapsam dışı:** Zone-spesifik potion (proposal §8: ilk turda YOK).

#### MRNG-087 — 0.7 UI Wiring for Zones, Upgrades, Potions, and Teleport
- **Amaç:** `UIController.luau` (0.6'da kurulan HUD mimarisi ÜZERİNE) — kilitli kartların gerçek
  kartlara dönüşmesi, Potions panelinin gerçek envanter+aktivasyon UI'sine dönüşmesi, Teleport'un
  gizli/kilitliden fonksiyonel zone-seçici'ye dönüşmesi, üst-orta şeritte aktif-zone/potion-süresi
  gösterimi (proposal §6, "yalnız aktif olan bilgi gösterilir" ilkesi).
- **Bağımlılık:** MRNG-081/082 (zone), MRNG-084 (upgrade), MRNG-086 (potion) — hepsi backend
  hazır olmalı, UI en son bağlanır (D2 disiplini: UI mevcut remote'lara bağlanır, yeni mantık
  İCAT ETMEZ).
- **Etkilenen:** `UIController.luau`, `GamepadController.luau` (yeni panellerin odak zinciri),
  ilgili yeni controller'lar (`ZoneController`/`PotionController` gibi, D2 ayrımına uygun).
- **Kabul kriteri:** §6a Art Direction dili korunur (faceted/chamfered, referans-UI yalnız
  yapısal ilham); mobil ≥44px + gamepad odak MEVCUT disiplinle tutarlı (MRNG-072 deseni).
- **Otomatik test:** Yok (UI, görsel/manuel doğrulama ağırlıklı).
- **Manuel test:** MRNG-073 tarzı screen_capture paketi (yeni paneller dahil).
- **Risk kapısı:** UI dağınıklığı — ORTA (proposal §10), art-director/kullanıcı incelemesi.
- **Kapsam dışı:** Rebirth (asla eklenmez, proposal §3 kesin kural).

### Sertleştirme ve kapanış

#### MRNG-088 — Security, Economy, Migration, Multiplayer, and Performance Regression
- **Amaç:** MRNG-054/055/057 tarzı TAM regresyon turu — 0.7'nin TÜMÜ için.
- **Bağımlılık:** MRNG-080–087 tamamlanmış olmalı.
- **Kabul kriteri:** Sıfır regresyon 0.6 davranışında (luckLevel=0/zone-bonus=0/potion=0 senaryosu
  MRNG-082'nin regresyon-sıfır garantisiyle eşleşir); yeni her remote'un T-24+ threat-model
  satırı + fuzz testi PASS; migration fixture'ları PASS; çoklu-client zone/potion senkronu doğru;
  mobil/düşük-uç performans bütçesi içinde.
- **Otomatik test:** Tüm yukarıdaki görevlerin test paketlerinin BİRLEŞİK çalıştırılması.
- **Manuel test:** Gerçek çoklu-oyuncu oturumu (kullanıcının kendi ortamı), 30dk soak.
- **Risk kapısı:** HER kategori (güvenlik istisnası listesinin TAMAMI) — tek bir kırmızı test bile
  MRNG-089'u BLOKE eder.
- **Kapsam dışı:** Yeni özellik eklenmesi (bu görev yalnız DOĞRULAMA).

#### MRNG-089 — 0.7 Manual QA, Rollback Drill, Completion, and Closure
- **Amaç:** `21_0_7_MANUAL_QA_PLAN.md`'nin çalıştırılması + rollback tatbikatı (proposal §2
  "her checkpoint hash-doğrulanmış kopyalama + soğuk-yeniden-açılış" disiplini) +
  `docs/handoffs/0.7_COMPLETION.md` yazımı + `CURRENT_STATE.json` → "0.7 KAPANDI".
- **Bağımlılık:** MRNG-088 PASS.
- **Kabul kriteri:** `21_0_7_MANUAL_QA_PLAN.md`'deki TÜM otomatik-doğrulanabilir madde PASS;
  fiziksel-donanım maddeleri (0.6 disipliniyle AYNI) standing checklist olarak kalır, kapanışı
  BLOKE ETMEZ (0.6 kapanış kararıyla TUTARLI).
- **Otomatik test:** MRNG-088'in tekrar çalıştırılması (final doğrulama).
- **Manuel test:** Rollback tatbikatı (v2→v3 migration'ı geri alma senaryosu, gerçek DataStore'a
  DOKUNMADAN — Studio mock profil ile).
- **Risk kapısı:** Kapanış SONRASI `docs/planning/0.9_FINAL_REVISION_BACKLOG.md` süreci devam
  eder (kozmetik notlar orada toplanır, 0.7 kapanışını BEKLEMEZ/BLOKE ETMEZ).
- **Kapsam dışı:** 0.8 planlaması (ayrı, bu görevden SONRA başlar — "Sürüm disiplini" bölümüne
  bakınız).

## Bağımlılık grafiği (özet)

```
MRNG-075 (onay kapısı)
  ├─→ MRNG-076 (zone tasarımı)
  │     └─→ MRNG-077 (ekonomi) ──┐
  ├─→ MRNG-077 (ekonomi) ────────┤
  ├─→ MRNG-078 (şema) ←──────────┤ (077 upgrade-şema uyumunu etkiler)
  └─→ MRNG-079 (güvenlik) ←──────┘ (076+078 remote şeklini etkiler)

MRNG-080 (migration) ← 078
MRNG-081 (zone unlock) ← 080, 077, 079
MRNG-082 (zone-luck RNG) ← 081, 077
MRNG-083 (world) ← 076, 081
MRNG-084 (upgrade track'ler) ← 077, 080
MRNG-085 (potion envanter) ← 080, 077
MRNG-086 (potion aktivasyon) ← 085, 082, 079
MRNG-087 (UI) ← 081, 082, 084, 086  [HEPSİ hazır olmalı]
MRNG-088 (regresyon) ← 080-087 tamamı
MRNG-089 (kapanış) ← 088
```

## Açık kalan riskler (özet — detay ilgili spec'te)

| Risk | Kategori | Kapı |
|---|---|---|
| Zone-luck formülünün gerçekten azalan-getirili olması (mevcut LuckMath DEĞİL) | RNG/odds | MRNG-077+082 |
| Şema alan-yerleşimi (progression tablosu mu, ayrı mı) | Şema | MRNG-078 |
| Shard Gain track'in kendi-kendini-büyütmesi | Ekonomi | MRNG-077 |
| Potion çoklu-kaynak anti-exploit (receipts'in yanlış kullanılması) | Güvenlik | MRNG-079+085 |
| Client'ın zone'u görmesi (yeni bilgi ifşası) | Güvenlik/T-20 sınıfı | MRNG-079+082 |
| Kilitli-zone fiziksel giriş engeli tasarımı | Core gameplay | MRNG-081+083 |

## Sürüm disiplini

0.8 ve 0.9 bu belgede AYRINTILI PLANLANMADI — yalnız yer tutucu:
- **0.8 (yer tutucu):** MRNG-089 kapanışından SONRA, kullanıcı onayıyla planlanır. Muhtemel aday
  alanlar (henüz ONAYLANMADI): **Auto-Roll Eligibility** (yalnız `FeatureFlags.AUTO_ROLL_ENABLED`
  ayrı ürün kararıyla açılırsa anlamlı), **Zone Progression Support** (zone kilit eşiklerini
  hafifletme track'i — kalıcı-kazanım felsefesini trivialize etmeme garantisi ayrı tasarım
  gerektirir), **Discovery Potion** (matematiksel etki + gösterilen-odds davranışı + zone-özel
  havuz etkileşimi + duplicate/undiscovered mutation davranışı + pity etkileşimi + ekonomi/exploit
  riski TANIMLANMADAN onaylanmaz — bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md` §6), zone-özel potion'lar,
  Future Zone C+, ekonomi ikinci-tur dengeleme. **İCAT EDİLMEDİ, yalnız olası yön notu — 0.7'de bu
  dört kavram için hiçbir tasarım/implementasyon işi yapılmaz (kullanıcı kararı, 2026-07-22).**
- **0.9 (yer tutucu):** `docs/planning/0.9_FINAL_REVISION_BACKLOG.md`'nin kapanış turu (kullanıcının
  0.7-0.9 boyunca biriktirdiği kozmetik/polish notlarının atomik mini-görevlere dönüştürülüp
  yürütüldüğü sürüm) + final release candidate.

Kişisel/kozmetik revizyon sprinti 0.9 sonuna kadar ERTELENİR (bkz. `mutation-rng-revision-backlog-
process` — kullanıcı kararı). Bu kural 0.7 boyunca da geçerli: kullanıcı bir kozmetik not
verirse `0.9_FINAL_REVISION_BACKLOG.md`'ye KAYDEDİLİR, hemen UYGULANMAZ (güvenlik-istisnası
maddeleri hariç).

## Branch ve koruma

Tüm bu 5 belge `proposal/0.7-progression-expansion` dalında commit edilir, **main'e merge
EDİLMEZ**. Dal `main` ile güncel (fast-forward, `eb9f0d8`). MRNG-075+ implementasyonu
BAŞLAMADIĞI için `Place1.rbxl`/world/kaynak-kod/schema/economy/remote/hook bu turda HİÇ
değişmedi — `git diff main proposal/0.7-progression-expansion` yalnız 5 yeni planlama belgesini
gösterecek.
