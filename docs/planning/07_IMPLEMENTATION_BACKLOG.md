# 07 — İmplementasyon Backlog'u

Tarih: 2026-07-20
Kurallar: takvim/saat tahmini YOK; karmaşıklık XS/S/M/L/XL. Aksi belirtilmedikçe her task: (a) tek başına commit edilebilir, (b) `09_TEST_MASTER_PLAN.md`'deki ilgili test paketini içerir, (c) sorumlusu ana Claude'dur (luau-scripter uyarlanana kadar), (d) MCP erişimi: `execute_luau` + `multi_edit`/`script_read` (deploy), Studio object değişikliği yalnızca task kapsamındaki yollarla sınırlıdır. Acceptance criteria sürüm DoD'lerine bağlanır; burada task-özel kabul koşulu yazılır.

## Epic yapısı

- **E1 Altyapı/Repo** · **E2 RNG Çekirdeği** · **E3 Remote/Güvenlik** · **E4 Placeholder UI/UX** · **E5 Persistence** · **E6 Envanter/Equip** · **E7 Ekonomi/Progression** · **E8 Sosyal** · **E9 Zone/İçerik Pipeline** · **E10 Platform/Girdi/Performans** · **E11 Monetization Temeli** · **E12 Hook Contracts** · **E13 Test/Tooling** · **E14 Agent Uyarlama (kod dışı)**

## 0.1 Task'ları

| ID | Başlık ve açıklama | Epic | Ön koşul | Blokladıkları | Kx | Risk | Task-özel acceptance / çıktı |
|---|---|---|---|---|---|---|---|
| MRNG-001 | Git repo + `.gitignore` + `src/`, `tools/`, `builds/` yapısı; ilk commit (docs + boş iskelet) | E1 | Kullanıcı onayı | Tümü | XS | D | `git log` 1 commit; `builds/` ignore'da |
| MRNG-002 | Deploy akışı: `src/` → Studio scripti (MCP multi_edit) + eşitlik doğrulama komutu | E1 | 001 | Tüm kod task'ları | M | O — R-15 | Örnek modül gidiş-dönüş birebir aynı |
| MRNG-003 | `Config`, `Types`, `RarityConfig` modülleri | E2 | 002 | 005,006,007 | S | D | `--!strict` temiz; RarityConfig 5 katman |
| MRNG-004 | Rig doğrulama: solo Play'de R15 teyidi + respawn davranış notu | E13 | — | 020 (0.2 equip) | XS | D | Not `10_DECISION_LOG.md` ADR-003'e işlenir |
| MRNG-005 | `MutationCatalog` v1: 12+ placeholder mutation, tüm alanlar (D4) | E2 | 003 | 006,008 | S | D | validate_catalog (010) temiz |
| MRNG-006 | `RNGEngine` + `RNGShared`: katman-önce-seçim, luck kancası (pasif), effective odds fonksiyonu | E2 | 003,005 | 008,030 | M | O | Deterministic seed testleri geçer |
| MRNG-007 | `Validators` + `RateLimiter` modülleri (tüm remote şemaları tek yerde + per-player token bucket — güvenlik altyapısının çekirdeği) | E3 | 003 | 008 | M | O | Fuzz matrisi (T-14/15) geçer |
| MRNG-013 | `HookRegistry` taslağı: hook-ID kelime hazinesi (API sözleşmesi değil; validate_catalog'un doğrulama kaynağı) | E12 | 003 | 005,010 | XS | D | Katalogdaki tüm hook ID'leri registry'de |
| MRNG-008 | `RollService` + Remotes (RollRequest/RollResult/StateSync) + oturum envanteri | E3 | 006,007 | 009,020 | M | O | 2-client smoke: bağımsız roll'lar |
| MRNG-009 | Placeholder UI: Roll butonu, reveal metni, odds ekranı, envanter listesi (kodla üretilen) | E4 | 008 | — | M | D | Odds ekranı `getEffectiveOdds`'tan besleniyor (ayrı tablo YOK) |
| MRNG-010 | `tools/validate_catalog.luau` + `tools/rng_simulation.luau` | E13 | 005,006 | 0.1 DoD | M | D | 10^6 sim toleransta; rapor çıktısı dosyalanır |
| MRNG-011 | `DevTools` v1: grantShards/forceRoll/clearSession komutları (Studio-only) | E13 | 008 | Testler | S | D | Canlı-benzeri modda reddediliyor (T-17) |
| MRNG-012 | Roll etkileşim bölgesi: `Workspace/Map` + placeholder Part + prompt | E4 | 002 | 008 | XS | D | FTUE adımı: spawn→bölge→roll akıyor |

## 0.2 Task'ları

| ID | Başlık | Epic | Ön koşul | Blokladıkları | Kx | Risk | Acceptance / çıktı |
|---|---|---|---|---|---|---|---|
| MRNG-020 | ProfileStore vendorlama + sürüm sabitleme + ADR-004 kapanışı | E5 | Publish (S-1) | 021+ | S | O | `src/ThirdParty/ProfileStore/`; lisans notu |
| MRNG-021 | `DataService`: load/save/session lock/read-only (tüm yazımlar kapalı + save yasağı)/karantina (ileri-versiyon dahil)/load-cooldown/**profil-başına seri yürütme kuyruğu** | E5 | 020 | 022-025 | L | Y — R-05 | 10 rejoin döngüsü kayıpsız; kill-server kurtarma; T-19/T-23 fixture'ları |
| MRNG-022 | Şema v1 + migration çerçevesi + fixture'lar | E5 | 021 | 0.3+ şema işleri | M | O | v0→v1 fixture testi |
| MRNG-023 | `InventoryService`: storage cap, duplicate sayacı, AutoShards temeli | E6 | 021 | 024,030 | M | O | Cap dolu senaryosu; duplicate akışı |
| MRNG-024 | `EquipService` + EquipRequest + Validators genişletme + FullForm bastırma kuralı (SalvageRequest 0.3'e taşındı) | E6 | 023 | 025 | M | O | T-04 matrisi temiz |
| MRNG-025 | Server-side görsel uygulama v1: EquipService karaktere accessory/renk/scale uygular (tüm client'lara doğal replikasyon), respawn'da idempotent reapply; client `CharacterVisualController` yalnız yerel cila iskeleti | E6 | 024,004 | 040 | L | O — R-04 | 20 respawn: leak yok; 2. client'ta görsel doğrulanır |
| MRNG-026 | Persistence test paketi (rejoin, fail/retry mock, BindToClose) | E13 | 021 | 0.2 DoD | M | D | 09 §5 tamamı yeşil |

## 0.3 Task'ları

| ID | Başlık | Epic | Ön koşul | Blokladıkları | Kx | Risk | Acceptance / çıktı |
|---|---|---|---|---|---|---|---|
| MRNG-030 | `EconomyService`: Shards akışı, salvage aktifleştirme, maliyet eğrileri Config'te | E7 | 023 | 031,032 | M | O — R-06 | Race testi (çift salvage) temiz |
| MRNG-031 | `ProgressionService`: Luck/RollSpeed/Storage + PurchaseUpgradeRequest | E7 | 030 | 032 | M | O | Tavan/yetersiz bakiye redleri |
| MRNG-032 | Luck→RNG bağlama: önbellekli tablolar + odds UI güncellemesi | E2 | 031,006 | 0.3 DoD | M | O | Luck'lı simülasyon raporu |
| MRNG-033 | Collection Index + UI listesi | E7 | 023 | 042 | S | D | Salvage sonrası collection kalıcı |
| MRNG-034 | `SocialService.announce` + AnnounceRare + banner (KAPSAM: tek-sunucu; cross-server MessagingService duyurusu post-launch kararı) + 1/sn throttle/coalescing | E8 | 008 | — | S | D | Flood testi (3 eşzamanlı) |
| MRNG-037 | FTUE yönlendirme v1 (parlayan hedef/ok; `ftue_step` funnel'ının ürettiği akış) | E4 | 009 | — | S | D | Yeni profil 90 sn'de ilk roll'a ulaşır |
| MRNG-035 | `AnalyticsService` + D10 event seti v1 + audit log akışı | E13 | 021 | 0.3 DoD | M | D | Event'ler panelde görünür |
| MRNG-036 | `tools/economy_sim.luau` + bilanço raporu | E13 | 030,031 | 0.3 DoD | M | O | Net akış hedef bantta |

## 0.4 Task'ları

| ID | Başlık | Epic | Ön koşul | Blokladıkları | Kx | Risk | Acceptance / çıktı |
|---|---|---|---|---|---|---|---|
| MRNG-040 | Görsel replikasyon doğrulama + LOD + late-join/stream-in reapply + çıkışta temizlik (uygulama 025'te server-side kurulduğundan yeniden-mimari İÇERMEZ — feasibility düzeltmesi) | E10 | 025 | 041,050 | M | Y — R-07 | 3-client + late-join testi; leak taraması |
| MRNG-041 | InspectRequest (RF) + inspect UI | E8 | 040 | — | S | D | Hedef çıkarsa zarif hata |
| MRNG-042 | Leaderboard (OrderedDataStore, koleksiyon puanı) + titles v1 | E8 | 033 | — | M | O | Servis hatasında sessiz degrade |
| MRNG-043 | Zone sistemi: 2 zone placeholder geometri + pool'ların RNG'ye bağlanması | E9 | 032 | — | M | O | Boş pool fallback testi |
| MRNG-044 | Daily objective + UTC reset + şema v3 migration | E7 | 022,031 | — | M | O | Reset saati fixture testi |
| MRNG-045 | `InputController`: mobile dokunmatik (console mapping 0.5'e alındı → MRNG-057) | E10 | 009 | 0.5 | M | O — R-07 | Mobilde core loop 5 dk içinde, dokunma hedefleri ≥44px |
| MRNG-046 | `PerfProbe` + 05 bütçelerinin ilk tam ölçümü + StreamingEnabled testi | E13 | 040 | 0.4 DoD | M | O | Rapor dosyalanır |
| MRNG-047 | validate_catalog'un zorunlu adımlaştırılması (deploy öncesi otokontrol) | E9 | 010 | 0.5+ içerik | S | D | Hatalı katalog deploy'u bloklanır |
| MRNG-048 | Showcase podyumları (placeholder) | E8 | 040 | — | XS | D | Podyumda inspect çalışır |

## 0.5 Task'ları

| ID | Başlık | Epic | Ön koşul | Blokladıkları | Kx | Risk | Acceptance / çıktı |
|---|---|---|---|---|---|---|---|
| MRNG-050 | Pity v1: sayaç, override, UI açıklaması + şema v4 migration | E2 | 032 | 0.5 DoD | M | O | Pity istatistik testi |
| MRNG-051 | `MonetizationService`: ProcessReceipt idempotency + ürün-ID tablosu + stub testler (ürün YOK) | E11 | 021 | — | M | Y — T-10 | Çift receipt tek grant |
| MRNG-052 | Auto-roll/quick-roll teknik iskeleti (feature flag kapalı) | E11 | 031,051 | — | S | D | Flag kapalıyken erişilemez |
| MRNG-053 | **Hook contract freeze**: `HookBus` API + event sözlüğü + katalog hooks doğrulaması + sözleşme dokümanı | E12 | 040,009 | 0.6 tamamı | L | O — R-13 | Sözleşme sürümlendi; smoke testler |
| MRNG-054 | Tam güvenlik regresyonu: 04'ün tüm test kolonu + fuzz paketi | E3 | Tümü | 0.5 DoD | L | Y | Threat model imza tablosu dolu |
| MRNG-055 | Memory leak regresyon paketi (20 respawn/10 rejoin/30 dk soak) | E13 | 040 | 0.5 DoD | M | O | 05 kriterleri yeşil |
| MRNG-056 | Closed alpha checklist + rollback prosedür provası + `builds/Place1_v0_5.rbxl` | E1 | Tümü | 0.6 | S | D | Prova kaydı dosyalanır |
| MRNG-057 | Console gamepad mapping (PC'ye bağlı gamepad ile doğrulama) | E10 | 045 | 0.5 DoD | S | D | Odak navigasyonuyla roll/equip yapılır |

## Sürüm-bağımsız (kod dışı, herhangi bir anda)

| ID | Başlık | Epic | Kx | Not |
|---|---|---|---|---|
| MRNG-090 | luau-reviewer uyarlaması (AGENT_AUDIT §5) | E14 | S | 0.1 review'undan önce bitmesi ideal |
| MRNG-091 | luau-scripter büyük uyarlaması | E14 | M | Bitene kadar implementasyon ana Claude'da |
| MRNG-092 | roblox-playtester uyarlaması | E14 | S | 0.2 sonundan önce |
| MRNG-093 | general-purpose-luau-notes.md'nin docs'a taşınması + analytics'in pasif arşivlenmesi | E14 | XS | Kullanıcı onayıyla |
| MRNG-094 | Görsel agent uyarlamaları (0.6 öncesi hazırlık; asset üretimi YOK) | E14 | M | 0.5 sırasında yapılabilir |

Tek-commit istisnaları: MRNG-021 ve MRNG-040 alt-commit'lere bölünebilir (load/save ayrı, replikasyon/LOD ayrı); her alt-commit yine tek başına yeşil olmalıdır.
