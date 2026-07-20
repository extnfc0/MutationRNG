# 13 — Plan Doğrulama Raporu

Tarih: 2026-07-20
Yöntem: (1) Ana Claude tutarlılık/scope/borç denetimi, (2) beş teknik agent'a paralel feasibility review (salt yorum, dosya/Studio değişikliği yasak talimatıyla), (3) çelişkilerin ana Claude tarafından çözülüp plan belgelerinin GÜNCELLENMESİ. Bu rapor bulguları ve yapılan düzeltmeleri kayıt altına alır.

## 1. Feasibility Review Sentezi

### roblox-architect bulguları → uygulanan düzeltmeler
| Bulgu | Karar | Uygulama |
|---|---|---|
| D8'de iki çelişen RNG modeli (düz toplam-weight vs katman-önce+uniform); D4 per-mutation weight anlamsız kalıyordu | KABUL — sözleşme düzeyi kusur | 03 §D8 yeniden yazıldı: iki aşamalı model, katman içi **weight-orantılı**, tek formül `P(m)=P(tier)×w/Σw`; RarityConfig'e açık `tierWeight`; 0.1 DoD "gözlenen == gösterilen" olarak netleşti |
| Luck önbellek anahtarı yalnız luckLevel'dı; zone/event bayat odds üretirdi | KABUL | Önbellek anahtarı `(luckLevel, zoneId, eventSetId)` yapıldı (03 §D8, 06 0.4) |
| Client-side equip görseli 0.4'te çöpe gidecekti | KABUL | Görsel uygulama 0.2'den itibaren SERVER-SIDE (03 §D2/D5, 06 0.2/0.4, MRNG-025/040 yeniden kapsamlandı; 040 L→M'ye indi) |
| validate_catalog 0.1'de henüz var olmayan HookBus sözlüğüne karşı doğrulayamaz | KABUL | İki katman ayrıldı: `HookRegistry` ID kelime hazinesi 0.1'de (yeni MRNG-013), HookBus API freeze 0.5'te (03 §D4) |
| StreamingEnabled kararı 0.4'e bırakılamaz | KABUL | Karar 0.1'e çekildi; kod ilk günden streaming-safe (03 §D3, 06 0.1) |
| InventoryService şemaya (022) bağlanmalı, DataService'e değil | KABUL | 08 grafiği düzeltildi |
| SalvageRequest 0.2'de karşılıksız | KABUL | 0.3'e taşındı (06, MRNG-024) |
| FTUE funnel'ı ölçülüyor ama üretilmiyordu | KABUL | MRNG-037 FTUE yönlendirme v1 (0.3) eklendi |
| 0.4 aşırı yüklü | KABUL (kısmen) | Console mapping 0.5'e (MRNG-057); replikasyon yükü zaten 0.2'ye kaydı |

### luau-scripter bulguları → uygulanan düzeltmeler
| Bulgu | Karar | Uygulama |
|---|---|---|
| "64-bit integer" ifadesi yanlış (Luau double, güvenli aralık 2^53) | KABUL | 03 §D8 düzeltildi + validate_catalog taşma kontrolü |
| Luck float→int yuvarlama kuralı tanımsızdı | KABUL | Sabit kural: ×10^4 ölçek, `math.floor`, taban 1 (03 §D8) |
| `os.clock()` cooldown için yanlış API | KABUL | `os.time()` / `workspace:GetServerTimeNow()` (03 §D6) |
| RNGShared↔RNGEngine ikizlenmesi sapma riski | KABUL | Eşdeğerlik testi 0.1 DoD'ye zorunlu eklendi (03 §D3, 06 0.1) |
| İlk tam-state hidrasyon remote'u eksikti | KABUL | `ProfileReady` remote'u eklendi (03 §D6) |
| StateSync delta/error ayrımı şemasızdı | KABUL | Tagged payload `{kind="delta"|"error"}`; meşru red kodları (ROLL_COOLDOWN, STORAGE_FULL) enumerate edildi (03 §D6) |
| FullForm slot semantiği tanımsızdı | KABUL | Bastırma kuralı tanımlandı (03 §D4) |
| `limited` zaman birimi belirsizdi | KABUL | UTC epoch saniye (03 §D4) |
| Pity için rarity rank alanı garanti değildi | KABUL | RarityConfig'e ordinal rank 0.1 kapsamında (06 0.1) |
| Audit buffer sınırsızdı | KABUL | 5000 kayıtlık ring buffer (03 §D8) |
| MRNG-007 S küçümseme; 025 M→L; 040 XL riski | KABUL | 007 M, 025 L yapıldı; 040 server-side kararıyla M'ye indi |
| Receipts LRU-200 replay penceresi | KABUL (luau-reviewer ile örtüştü) | Budama kaldırıldı (03 §D7) |
| EquipRequest'te `slot` alanı fazlalık | RED (kayıtlı karar) | Alan korunuyor: client niyetini açık yazar, server katalogla çapraz doğrular; fazladan doğrulama yüzeyi değil ek tutarlılık kontrolüdür. FullForm bastırma kuralı D4'te netleştiği için belirsizlik kalmadı |

### luau-reviewer bulguları → uygulanan düzeltmeler
| Bulgu | Karar | Uygulama |
|---|---|---|
| T-18 cross-service envanter yarışı (en yapısal boşluk) | KABUL | Profil-başına seri yürütme kuyruğu (03 §D3/D6, 04 T-18, kuruluş 0.2 — 0.3 ekonomisi açılmadan) |
| T-19 rejoin ile DataStore kota DoS | KABUL | Load-cooldown (03 §D7, 04 T-19) |
| T-20 Inspect veri ifşası | KABUL | Whitelist yanıt + hedef-çeşitliliği limiti (03 §D6, 04 T-20) |
| T-21 açılmamış limited sızması | KABUL | Client katalog snapshot filtresi (03 §D4, 04 T-21) |
| T-22 roll kilidi self-DoS | KABUL | pcall+garanti release+TTL (03 §D6, 04 T-22) |
| T-23 ileri schemaVersion | KABUL | `> CURRENT` → karantina (03 §D7, 04 T-23) |
| Receipts budaması replay açar | KABUL | Budama kaldırıldı (03 §D7) |
| Read-only yalnız roll'u kapatıyordu | KABUL | TÜM yazımlar + save yasağı (03 §D7, 06 0.2) |
| AnnounceRare global throttle yok | KABUL | 1/sn + coalescing (04, 06 0.3) |
| remote_abuse örneklemesi low-and-slow'u kaçırır | KABUL | Event örneklenir, sayaçlar örneklenmez (04) |
| "Aynı transaction bloğu" ifadesi gerçek atomiklik değil | KABUL (dil düzeyinde) | D7 zaten "kayıt başarısından sonra dış etki" sırasını kuruyor; kritik grant'lerde save-confirm beklenir notu bu raporla kayda geçti — implementasyonda MRNG-021 acceptance'ına dahil |
| Roll dakika tavanı (bot) | KABUL | Profile bağlı sunucu tavanı (03 §D6) |

### roblox-playtester bulguları → uygulanan düzeltmeler
| Bulgu | Karar | Uygulama |
|---|---|---|
| 0.3 acceptance `%X` placeholder imzalanamaz | KABUL | Somut sayılara bağlandı (06 0.3) |
| 0.5 receipt testi "ürün oluşturulmaz" ile çelişiyordu | KABUL | Mock ProcessReceipt birim testi; gerçek satın alma ayrı yamaya (06 0.5, 09 §6) |
| src↔Studio "eşitlik", "hatasız", "tamamlanabilir", "kritik" tanımsızdı | KABUL | Satır-hash yöntemi, hata tanımı, 5 dk/44px/30FPS kriterleri, 04 severity eşlemesi (06) |
| Late-join, mid-roll disconnect, equip-anında-ölüm, streaming reapply, announce yarışı eksikti | KABUL | 09 §3/§4'e yeni test satırları |
| 15-player Studio'da temsili değil | KABUL | Worst-case sentetik sunucu yükü + gerçek doluluk alpha'da (09 §4) |
| iOS ve zayıf ağ eksikti | KABUL | 09 §7'ye eklendi |
| 0.6 pass'lerinin ölçülebilir "done" kriteri yok | KISMEN KABUL | 0.6 doğası gereği nitel; objektif çapa "final performans regresyonu" + accessibility pass'ine ölçülebilir kontrol listesi 0.6 planlamasında yazılacak (0.5 kapısında iş kalemi) |

### analytics rol kontrolü
Agent kendi beyanıyla doğruladı: **oyun analitiği agent'ı değil, AI pipeline meta-kalite denetçisi**; cycle altyapısı (loglar, patterns.md, ai-developer) olmadan işlev göremez ("Hayır"). AGENT_AUDIT'teki "bu projede kullanılmamalı" kararı teyit edildi. Oyun analitiği planı 03 §D10'da ana Claude tasarımıdır.

## 2. Tutarlılık Denetimi (ana Claude)

- Roadmap ↔ mimari: 06'daki her sistem 03'te bir bölüme bağlanıyor; düzeltmeler sonrası D5/D6 ile 0.2/0.4 kapsamları aynı modeli anlatıyor. UYUMLU.
- Data schema ↔ roadmap: v1(0.2)→v2(0.3)→v3(0.4)→v4(0.5) zinciri sürüm içi migration kuralına uygun; tüm roadmap sistemlerinin alanları D7 şemasında karşılıklı. UYUMLU.
- Remote listesi ↔ threat model: D6'daki 9 remote'un tamamı 04'te en az bir tehdit satırıyla eşleşiyor; "yeni remote = threat satırı + Validators + fuzz" kuralı CLAUDE.md'de. UYUMLU.
- 0.6'ya teknik sarkma: roadmap'te 0.6 kapsamına giren tek teknik iş hook'ların DOLDURULMASI (asset tarafı); tüm sözleşmeler 0.5'te donuyor. SARKMA YOK.
- Backlog ↔ acceptance: her sürüm DoD kalemi en az bir task'ın acceptance'ına bağlandı; 09 "zorunlu sürüm" kolonu DoD'leri türetiyor. UYUMLU.
- Test planı ↔ riskler: R-04/05/06/07 ve T-01..T-23 test satırlarıyla eşlendi (09 §10). UYUMLU.
- Agent sorumluluk çakışması: implementasyon tek sahipte (ana Claude, V-8); görsel agentlar 0.6 kilidinde; çakışma yok.

## 3. Scope Denetimi

Core loop için zorunlu olmayan ve 0.5 öncesinden ÇIKARILMIŞ olanlar: trading, crafting, battle pass, boss/combat, mastery, quest zinciri, friend bonus, cross-server announce, ikinci para birimi. Kalan her 0.1-0.5 kalemi ya core loop (roll/envanter/equip/ekonomi/persistence) ya güvenlik ya da ölçüm gereksinimi. "3M ziyaret süsü" kategorisinde kalem tespit edilmedi; viral yüzeyler (announce, inspect, showcase) düşük maliyetli ve retention'a doğrudan bağlı. MVP daraltma fırsatı: 0.4'teki leaderboard+titles istenirse alpha sonrasına çekilebilir — bilinçli olarak tutuldu (sosyal flex çekirdek fantezinin parçası).

## 4. Teknik Borç Denetimi (0.5 sonu hedef durumu)

Planlı/kabul edilen borçlar (severity ile):
| Borç | Severity | Karar |
|---|---|---|
| Gerçek ürünle receipt testi yapılmamış olması (ürünler yok) | Medium | Ürünler oluşturulduğunda zorunlu doğrulama yaması; high değil çünkü akış mock'la kanıtlı |
| 15-player gerçek doluluk ölçümünün alpha'ya bağlı olması | Medium | Alpha çıkış kriteri olarak kayıtlı |
| Gerçek DataStore kesintisi taklit edilemez | Low | Mock + kabul edilen risk (09 §5) |
| Console gerçek donanım sertifikasyonu | Low | Gamepad emülasyonuyla sınırlı; launch öncesi ele alınır |
| Bot'lara karşı tam koruma iddiası yok (T-12) | Medium | Tavan+anomali ile sınırlandı; kabul edilen kalan risk |

High/Critical borç: YOK. ADR-009 kuralı ("high/critical 0.6'ya taşınamaz") bu tabloyla uyumlu.

## 5. Sonuç

Plan, feasibility bulgularıyla güncellenmiş haliyle iç tutarlıdır ve 0.1 implementasyonuna hazırdır. Kalan blokerler yalnızca kullanıcı kararlarıdır: S-1 (publish zamanı), S-2 (mutation modeli onayı), S-4 (monetization ilkeleri), S-6 (GitHub repo adı/görünürlüğü) — bkz. `11_OPEN_QUESTIONS_AND_ASSUMPTIONS.md`.
