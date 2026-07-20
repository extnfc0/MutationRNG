# 09 — Test Master Planı

Tarih: 2026-07-20
Otomasyon seviyeleri: **A** = komutla tam otomatik (DevTools/tools scripti), **YA** = yarı otomatik (script kurar, insan gözler), **M** = manuel playtest.
"Blocker" = başarısızlık ilgili sürümün release'ini bloklar.

## 1. Birim/Saf Modül Testleri (A)

| Test | Amaç | Setup | Adımlar | Beklenen | Zorunlu sürüm | Blocker |
|---|---|---|---|---|---|---|
| Validators matrisi | T-04/14/15 şema redleri | `tools/test_validators.luau` | Geçerli + 20 geçersiz payload çeşidi | Geçersizlerin tümü red, sayaç artar | 0.1 | EVET |
| RNGShared odds | Gösterim matematiği | Sabit katalog fixture | 1/N hesapları, luck'lı effective odds | Elle hesaplanan değerlerle birebir | 0.1 | EVET |
| RNGEngine deterministik | Seed'li tekrarlanabilirlik | `RNGEngine.new(seed)` | Aynı seed 2 koşu | Aynı dizi | 0.1 | EVET |
| Ekonomi eğrileri | Maliyet/salvage fonksiyonları | Config fixture | Seviye 0→max maliyet toplamı | Bantta, taşma yok | 0.3 | EVET |
| Migration zinciri | v0→vN veri taşıma | Her sürümün fixture profilleri | Zincirleme migrate + doğrulama | Alan kaybı yok, bilinmeyen alan atılır (T-16) | Şema değişen her sürüm | EVET |

## 2. RNG Simülasyonu (A)

- Amaç: gösterilen odds = gerçek dağılım kanıtı (D8).
- Setup: `tools/rng_simulation.luau`, 10^6 çekiliş; varyantlar: luck 0 / luck orta / luck max / zone pool / pity aktif (0.5).
- Beklenen: katman frekansı toleransta (Epic altı |Δ|/beklenen < %2; ultra-nadir katmanlar Poisson %95 aralığında); pity varyantında maksimum kuraklık ≤ eşik.
- Zorunlu: 0.1'den itibaren her RNG dokunuşunda. **Blocker: EVET.**

## 3. Entegrasyon / Solo Playtest (M + YA)

| Test | Amaç | Adımlar | Beklenen | Sürüm | Blocker |
|---|---|---|---|---|---|
| FTUE akışı | İlk 90 sn | Yeni profil → spawn → bölge → ilk roll → equip önerisi | Takılmasız akış; ilk roll garantisi çalışır | 0.1 (kalıcılıksız), 0.2+ tam | EVET |
| 50 ardışık roll | Stabilite | DevTools hızlandırmalı | Hata/leak yok | 0.1 | EVET |
| Equip/unequip race | Çift istek | Aynı anda 2 EquipRequest scripti | Tek sonuç, tutarlı state | 0.2 | EVET |
| Ölüm/respawn | Görsel bütünlük | Equip'liyken öl → respawn ×20 (ayrıca art arda hızlı respawn) | Görsel geri gelir; instance/connection sayısı sabit | 0.2 | EVET |
| Equip sırasında ölüm | In-flight race | Equip isteğinin hemen ardından öl | Çift/eksik görsel yok; state tutarlı | 0.2 | EVET |
| Roll uçuşta iken disconnect | Mid-roll çıkış | RollRequest sonrası sonuç dönmeden çık → gir | Sonuç ya kayıtlı ya hiç işlenmemiş (yarım state yok); roll kilidi asılı kalmaz (T-22) | 0.2 | EVET |
| Rejoin + hemen respawn | Kombinasyon | Gir → reapply → anında öl → respawn | Görsel iki kez doğru uygulanır; leak yok | 0.2 | EVET |
| Duplicate roll | AutoShards | Aynı mutation'ı 2. kez çek (DevTools force) | Shards akışı, envanter şişmez | 0.2/0.3 | EVET |
| Aşırı nadir sonuç | Uç akış | DevTools force en nadir FullForm | Reveal + announce + kayıt sorunsuz | 0.3 | EVET |
| Envanter full | Cap davranışı | Cap'e kadar doldur → roll | Tanımlı davranış (red + UI açıklama), veri bozulmaz | 0.2 | EVET |

## 4. Multiplayer (Start Server + Players) (M)

| Test | Amaç | Setup | Beklenen | Sürüm | Blocker |
|---|---|---|---|---|---|
| 2-player smoke | İzolasyon | 2 client | Roll'lar/profiller bağımsız | 0.1/0.2 | EVET |
| 3-player replikasyon | Görsel + sosyal | 3 client | A'nın equip'i B/C'de; inspect; announce herkese | 0.4 | EVET |
| Late-join replikasyonu | Sonradan giren | A equip'liyken B girer | B, A'nın mevcut görselini görür | 0.4 | EVET |
| Inspect anında çıkış | Edge | B'yi inspect ederken B çıkar | Zarif hata kodu; crash yok | 0.4 | EVET |
| Announce eşzamanlılığı | Broadcast seli | Aynı anda 3+ Epic+ (DevTools force) | 1/sn throttle + coalescing çalışır | 0.4 | EVET |
| Streaming reapply | Stream-out/in | Düşük radius; B uzaklaş-yaklaş | B'nin karakteri stream-in'de görselleriyle döner; roll bölgesi stream-out'ta akış kırılmaz | 0.4 | EVET |
| Oyuncu çıkışı temizliği | Leak | B çıkar | B'nin görsel/bağlantı kalıntısı yok | 0.4 | EVET |
| Worst-case doluluk | Bütçe (kötü durum) | Sunucu-taraflı sentetik yük: 15 profil, tümü tam equip'li + eşzamanlı roll simülasyonu | Server bütçeleri yeşil | 0.5 | EVET |
| 15-player gerçek doluluk | Bütçe (gerçek) | Yayınlanmış place, closed alpha oyuncuları (Studio'da 15 client temsili DEĞİL — kabul edilen sınır) | 05 bütçeleri yeşil; client ölçümü hedef cihazda | 0.5/alpha | EVET (alpha çıkışı için) |

## 5. Persistence Dayanıklılığı (YA)

| Test | Amaç | Adımlar | Beklenen | Sürüm | Blocker |
|---|---|---|---|---|---|
| Rejoin ×10 | Kayıp yok | Roll→çık→gir döngüsü | Veri birebir | 0.2 | EVET |
| Hızlı rejoin (lock) | T-07 | Çık ve ≤2 sn'de gir | Lock çözülür veya güvenli bekleme; çift profil yok | 0.2 | EVET |
| DataStore fail/retry | Dayanıklılık | Mock fail enjeksiyonu (DataService test kancası) | Retry/backoff; read-only mod; ezme yok | 0.2 | EVET |
| BindToClose | Kapanış | Studio stop / sunucu kapanışı | Son state kurtarılır | 0.2 | EVET |
| Karantina | Bozuk veri | Bozuk fixture yükle | Karantina anahtarı + read-only + telemetri | 0.2 | EVET |
| İleri-versiyon profili | T-23 | `schemaVersion = CURRENT+1` fixture | Migrate edilmez; karantina + read-only | 0.2 | EVET |
| Load-cooldown | T-19 | Scripted hızlı çık-gir ×20 | Cooldown devreye girer; kota tükenmez | 0.2 | EVET |
| Read-only tam kapsam | D7-c | Load-fail modunda equip/salvage/upgrade dene | TÜM yazımlar reddedilir; hiçbir save atılmaz | 0.2 | EVET |
| Yarım migration | Kesinti | Migration ortasında hata enjeksiyonu | Profil kaydedilmez; karantina/retry; yarım-taşınmış veri asla save edilmez | 0.2 | EVET |

## 6. Güvenlik / Remote Fuzz (A)

- Setup: `tools/fuzz_remotes.luau` — her remote için: yanlış tip, fazla alan, dev string (1 MB), derin tablo, yüksek frekans (500/sn), yetkisiz ID'ler.
- Beklenen: sıfır hata fırlatma (pcall sınırında yakalama), sıfır state değişikliği, `remote_abuse` sayaçları artar.
- Zorunlu: yeni remote eklenen her sürümde o remote'lar; 0.5'te tam paket. **Blocker: EVET.**
- Receipt idempotency (0.5): **mock ProcessReceipt çağrısıyla birim düzeyinde** — aynı purchaseId ×3 → tek grant, ikinciler PurchaseGranted döner (kayıtlıysa). Gerçek Studio test satın alması ürünler oluşturulmadan YAPILAMAZ; ürünler oluşturulduğunda ayrı doğrulama yaması. **Blocker: EVET.**
- Cross-service race (0.3): aynı frame'de EquipRequest+SalvageRequest, çift PurchaseUpgradeRequest → seri kuyruk tek tutarlı sonuç üretir (T-18). **Blocker: EVET.**

## 7. Platform Girdisi (M)

| Test | Sürüm | Beklenen | Blocker |
|---|---|---|---|
| Mobile emülasyon (layout/safe-area) + ≥1 gerçek Android VE ≥1 iOS cihaz (performans/dokunma; PerfProbe cihazda) | 0.4 | Core loop 5 dk içinde uçtan uca tamamlanır; dokunmatik hedefler ≥ 44 px eşdeğeri; cihazda FPS ≥ 30 | EVET (0.4) |
| Zayıf ağ koşulu (Studio network throttle/gerçek mobil ağ) | 0.5 | Yüksek gecikmede roll akışı bozulmaz; UI bekleme durumunu gösterir; çift istek oluşmaz | EVET (0.5) |
| Console (gamepad emülasyon) | 0.4 temel, 0.5 tam | Odak navigasyonu ile roll/equip yapılabilir | 0.5'te EVET |

## 8. Performans ve Bellek (YA)

- PerfProbe raporu: her 0.4+ sürüm DoD'sinde (05 bütçe tablosu). **Blocker: EVET.**
- 30 dk soak (0.5): otomatik roll döngüsü + periyodik respawn; memory plato, FPS stabil. **Blocker: EVET.**
- Leak regresyonu: 20 respawn + 10 rejoin sonrası: instance, connection, AnimationTrack sayıları başlangıç ±0. **Blocker: EVET.**

## 9. Görsel Hook Smoke (A) — 0.5

- HookBus event sözlüğündeki her event DevTools'tan tetiklenir → kayıtlı stub dinleyici loglar.
- Katalogdaki her `hooks` ID'si sözlükte mevcut (validate_catalog).
- Amaç: 0.6 başladığında sunum ekibinin (görsel agentların) kancaları hazır bulması. **Blocker: EVET (0.5).**

## 10. Kapsam Eşlemesi

- Threat model T-01..T-17 → §1, §5, §6 testlerine eşlendi (04'teki Test kolonu).
- Risk register R-04/05/06/07 → §3, §5, §1(ekonomi), §4/§8.
- Her sürümün DoD'si bu plandaki "zorunlu sürüm" kolonundan derlenir; blocker testi kırmızıyken release edilmez, istisnası yoktur.
