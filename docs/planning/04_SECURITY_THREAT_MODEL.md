# 04 — Güvenlik ve Exploit Tehdit Modeli

Tarih: 2026-07-20
Temel ilke: client yalnızca niyet gönderir (D6). Aşağıda Olasılık/Etki: D=Düşük, O=Orta, Y=Yüksek.

| ID | Tehdit | Saldırı yolu | Etki | Olasılık | Önleme | Detection/Telemetri | Test | Kalan risk |
|---|---|---|---|---|---|---|---|---|
| T-01 | Sahte roll sonucu | Client "şunu kazandım" iddiası | Y | Y | Sonuç yalnızca server üretir; client'tan sonuç kabul eden remote YOK (yapısal) | — (yüzey yok) | Fuzz: RollResult'ı C→S yönünde çağırma denemesi etkisiz olmalı | Yok denecek düzey |
| T-02 | Remote spam | `RollRequest`/`EquipRequest` flood | O (CPU/kuyruk) | Y | RateLimiter (token bucket) + oyuncu başına aktif tek roll + cooldown server saatinde | `remote_abuse` eventi, eşik aşan oyuncu loglanır | 09 §Fuzz: 500 istek/sn scripti | Düşük: meşru sınırın ayarı canlıda kalibre edilir |
| T-03 | Luck manipülasyonu | Client luck değeri göndermeye çalışır | Y | O | Luck yalnızca server state'inden okunur; remote'larda luck parametresi yok | Şema dışı payload sayacı | Fuzz: fazladan alanlı payload | Yok |
| T-04 | Inventory injection | `EquipRequest`'e sahip olunmayan/uydurma mutationId | O | Y | Validators: katalog + sahiplik + slot kontrolü; geçemeyen düşer | `remote_abuse{reason="not_owned"}` | Birim: geçersiz ID matrisi | Yok |
| T-05 | Equip edilmemiş mutasyonu gösterme | Client kendi karakter görselini lokal değiştirir | D (yalnız kendi ekranı) | Y | Diğer oyunculara görsel SERVER verisinden replike edilir; local sahtecilik başkasına görünmez | — | Multiplayer test: 2. client'ta doğrulama | Kabul: kendi ekranındaki sahtecilik zararsız |
| T-06 | Currency duplication | Satın alma/salvage yarışları, çift işlem | Y | O | Tüm bakiye mutasyonları tek servis (EconomyService) içinde sıralı; salvage sahiplik+equip kontrolü; işlem sonucu tek StateSync | Audit log (rollId/işlem kaydı); anormal bakiye deltası alarmı (0.5) | Race testi: aynı frame'de 2 salvage | Düşük; rollback prosedürü: audit log'dan oyuncu bazlı düzeltme |
| T-07 | Rejoin/save race | Hızlı çık-gir ile eski profili yükletme | Y | O | ProfileStore session locking; lock çözülmeden ikinci sunucu profili alamaz | `data_load_result{retries}` | 09: rejoin/disconnect senaryoları | Düşük (kütüphane kanıtlı) |
| T-08 | Trading dupe | — | — | — | Trading 0.x'te YOK (yapısal önleme) | — | — | Yok; trading eklenirse ayrı threat model ZORUNLU |
| T-09 | Potion consumption replay | Aynı potion'ı iki kez kullanma | O | O | Potion 0.x'te yok; eklenirse: kullanım profil yazımıyla atomik, `useId` idempotent | — | Eklenirse test eklenir | Kapsam dışı |
| T-10 | DevProduct receipt duplication | ProcessReceipt tekrar çağrısı ile çift grant | Y | O | `receipts[purchaseIdHash]` idempotency (D7); grant→kaydet→PurchaseGranted sırası; kayıt başarısızsa NotProcessedYet | `error_boundary{system="receipt"}` | 09: receipt idempotency stub testi (0.5) | Düşük |
| T-11 | Teleport/rejoin abuse | Zone/cooldown atlatma | D | O | Cooldown/pity profile'da saklanır, sunucuya değil oturuma bağlı değil | — | Rejoin sonrası cooldown devam testi | Düşük |
| T-12 | AFK macro / bot | Auto-roll botlaması | O (sunucu doluluğu, ekonomi enflasyonu) | Y | Roll aktif etkileşim gerektirir (buton/etkileşim); Roblox 20 dk AFK kick'i; auto-roll yalnızca GamePass ile ve oturum başına üst sınırlı | `session_summary` anomali (aşırı roll/saat) | Manuel: girişsiz sürede roll akışı durmalı | Orta: kararlı botlara karşı tam koruma iddia edilmez |
| T-13 | Memory/instance exhaustion | Spam ile server'da obje ürettirme | O | O | Roll görsel objeleri client-side; server kalıcı Instance üretmez; karakter görselleri bütçeli (05) | Server memory metriği (0.4 enstrümantasyon) | Soak test: 1000 roll sonrası instance sayımı sabit | Düşük |
| T-14 | Oversized payload | Dev string/tablolarla remote çağrısı | O | O | Validators: tip + uzunluk sınırı (string ≤ 64 char, tablo derinliği 1); parametresiz remote'larda ekstra arg reddi | `remote_abuse{reason="schema"}` | Fuzz: 1 MB string, iç içe tablo | Yok |
| T-15 | Invalid mutation ID | Katalogda olmayan ID ile istek | D | Y | Katalog lookup zorunlu; bilinmeyen ID düşer | `remote_abuse{reason="unknown_id"}` | Birim testi | Yok |
| T-16 | Data migration abuse | Eski schemaVersion taklidi ile alan enjeksiyonu | O | D | Migration'lar yalnızca bilinen alanları taşır (whitelist kopya); bilinmeyen alanlar atılır; doğrulama sonrası kayıt | Karantina + `data_load_result` | Migration fixture'ları (09) | Düşük |
| T-17 | Admin command abuse | DevTools komutlarının canlıda çalışması | Y | D | DevTools `RunService:IsStudio()` + ayrıca userId whitelist; production build'de klasör deploy edilmez | Komut kullanım logu | 09: canlı benzeri testte komut reddi | Düşük |
| T-18 | Cross-service envanter yarışı | EquipRequest + SalvageRequest aynı tick'te → biri equip ederken diğeri salvage eder (çift Shards / hayalet equip) | Y | O | **Profil başına seri yürütme** — profil değiştiren tüm işlemler tek kuyruktan (D3/D6); "EconomyService içinde sıralı" tek başına yetersizdi | Audit log tutarlılık taraması | Race testi: aynı frame'de equip+salvage | Düşük |
| T-19 | DataStore kota tüketimi (rejoin DoS) | Hızlı çık-gir döngüsüyle load isteği yakma → meşru oyuncular throttle/read-only'ye düşer | O | O | userId başına load-deneme cooldown'u; lock beklemek yerine hızlı red | `data_load_result{retries}` yoğunluk alarmı | Scripted hızlı rejoin ×20 | Düşük |
| T-20 | Inspect ile veri ifşası/scraping | InspectRequest'in fazla veri döndürmesi + sunucu taraması | O | O | Yanıt WHITELIST (yalnız gösterim alanları); Shards/pity/receipts asla dönmez; hedef-çeşitliliği limiti | İnspect frekans sayacı | Fuzz: yanıt alan denetimi | Düşük |
| T-21 | Açılmamış limited içerik sızması | Client'a replike katalogdan datamining | D (spoiler/operasyon) | Y | Client katalog snapshot'ı filtrelenir: `enabled=false` + açılmamış limited kayıtlar gönderilmez (D4) | — | Client kopyasında filtre testi | Yok |
| T-22 | Roll kilidi self-DoS | RollService hata yolunda "aktif 1 istek" kilidinin asılı kalması → oyuncu kalıcı roll yapamaz | O (availability) | O | pcall + garanti release (finally) + kilit TTL 10 sn (D6) | `error_boundary{system="roll"}` | Hata enjeksiyonu: RNG adımında error → kilit çözülür | Yok |
| T-23 | İleri schemaVersion enjeksiyonu | Kod rollback'i sonrası yeni-versiyon profil eski koda düşer; "bilinmeyen alan atma" veri kaybettirir | Y | D | `schemaVersion > CURRENT` → migrate ETME; karantina + read-only (D7) | Karantina telemetrisi | Fixture: CURRENT+1 profil yükleme | Düşük |
| T-24 | Zone-kilit/ilerleme veri ifşası | `GetProfileState`/`StateSync` payload'ına eklenen `unlockedZones`/`zoneProgress` fazla veri döndürür | D | Y | Yeni remote AÇILMADI — mevcut kanal yalnız KENDİ oyuncunun verisini taşır (T-20 ailesiyle AYNI ilke, InspectRequest yanıtına DAHİL EDİLMEZ) | — (yüzey yok, mevcut kanal) | Client kopyasında alan denetimi (mevcut SyncPayload testleriyle aynı desen) | Yok |
| T-25 | Zone çift-unlock / sahte-eşik iddiası | `ZoneUnlockClaimRequest`'e henüz eşiğe ulaşmamışken veya zaten-açık zone için çağrı | O | O | Eşik TAMAMEN server-side `ZoneProgressionService`'te `lifetimeRollCount`'tan hesaplanır (client zoneId dışında hiçbir şey göndermez, D6); zaten-açık zone idempotent no-op döner (ikinci yan etki YOK); unlock kalıcı — bir kez `true` asla `false`'a dönmez | `remote_abuse{reason="RATE_LIMITED"}` + `zone_unlocked` event (yalnız gerçek unlock'ta) | Fuzz: eşik-altı/zaten-açık/var-olmayan-zoneId/rate-limit matrisi (`tools/fuzz_zone_unlock_claim_request.luau`) | Yok |

## Kapatma Takvimi

- 0.1: T-01, T-02, T-03, T-14, T-15, T-22 (remote katmanı doğuştan güvenli kurulur; roll kilidi TTL'li doğar)
- 0.2: T-07, T-16, T-19, T-23 (persistence + migration + load koruması) — **read-only mod TÜM yazımları kapatır ve save yasağı içerir (D7); seri yürütme kuyruğu (T-18) DataService ile birlikte 0.2'de kurulur** ki 0.3 ekonomisi açıldığında yarış penceresi hiç doğmasın
- 0.3: T-04, T-06, T-11, T-18 doğrulaması (ekonomi + equip + audit + race testleri), T-21 (limited filtresi katalog replikasyonuyla)
- 0.4: T-05, T-13, T-20 (multiplayer replikasyon + enstrümantasyon + inspect)
- 0.5: T-10, T-12, T-17 + tüm modelin fuzz regresyonu (severity high/critical hiçbir madde 0.6'ya sarkamaz)
- 0.7 Faz B (MRNG-081): T-24, T-25 (zone-unlock yetki katmanı + StateSync/GetProfileState genişlemesi — `20_0_7_SECURITY_AND_REMOTE_SPEC.md` §2 taslağının gerçek koda dönüşü)

Ek telemetri kuralı: `remote_abuse` EVENT'i örneklenir ama SAYAÇLAR örneklenmez — low-and-slow istismar eşik alarmları sayaç üzerinden çalışır (D10 revizyonu).
AnnounceRare sunucu-geneli throttle: saniyede en fazla 1 duyuru + kuyruk/coalescing (broadcast seli önlemi).

## Genel Kurallar

1. Her yeni remote, bu dosyaya satır eklenmeden ve Validators şeması yazılmadan merge edilemez.
2. Exploit şüphesinde ilk adım: audit log + `remote_abuse` telemetrisi inceleme; ikinci adım: `Config.FeatureFlags` ile ilgili sistemin kapatılması.
3. Bu model closed alpha öncesi (0.5 DoD) luau-reviewer uyarlanmış haliyle bağımsız denetimden geçirilecek.
