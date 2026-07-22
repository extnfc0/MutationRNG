# 16. 0.7 Progression Expansion — Proposal (Boundary/Direction ONAYLANDI, İmplementasyon DEĞİL)

Statü: **BOYUT/YÖN ONAYLANDI (düzeltmelerle), 2026-07-22.** 0.6 sınırı, roll-giriş UX'i, Faz A
MRNG numaralandırması ve genel 0.7 yönü kullanıcı tarafından onaylandı — ancak bu onay 0.7
İMPLEMENTASYONUNU YETKİLENDİRMEZ. 0.7'nin kendisi (zone, upgrade track, potion sistemi, migration,
remote, ekonomi) yalnız ayrı bir Faz B tasarım/ekonomi/şema kapısından SONRA başlar. Hiçbir
`src/` dosyası, Studio dünyası, DataStore şeması, remote, hook veya ekonomi değeri bu belgeyle
DEĞİŞTİRİLMEDİ. Branch: `proposal/0.7-progression-expansion` (main'e yalnız bu PLANLAMA belgesi
merge edilir — bkz. "Onay Sonrası Gerekli Adımlar").

Bu belge gerçek koda dayanır — icat edilmiş varsayım değil: `RarityConfig.luau` (5 katman),
`ZoneConfig.luau` (2 zone, XZ-kutu tespiti), `EconomyConfig`/`ProgressionService` (Luck/RollSpeed/
Storage ZATEN VAR), `PityConfig` (pity ZATEN VAR), `HOOK_CONTRACT.md` (18 donmuş ID),
`FeatureFlags.luau` (auto-roll yapısal olarak KAPALI), `UIController.luau` (mevcut tek-panel UI).

**Not — yüklenen referans görseller:** Bu oturumda ekli görsel bulunamadı; kullanıcı bunu
doğruladı ve §6a'daki yazılı netleştirmeyi verdi (aşağıya bakınız).

---

## 0. Koruma Altyapısı (bu belgeyle BİRLİKTE, ayrı işlem olarak yapıldı)

- **Branch:** `proposal/0.7-progression-expansion`, `main`'den ayrıldı.
- **Korunan temel commit:** `6f90b3b9ecfa44c9d1b3ecc0a7305f6858251055` (main, "MRNG-061/062 r3:
  targeted revision on 6 user-flagged issues, checkpoint+screenshots").
- **Korunan temel `.rbxl`:** `D:\MutationRNG\builds\Place1_BASELINE_0.6_pre_0.7_proposal_20260722.rbxl`
  — boyut=216205 bayt, SHA256=`A4DAD277A33703B7BFF03866BDB8FC98043E0F7D791CD0F5FEAE11C3912563E0`,
  mtime=2026-07-22 02:33:32. Canonical `Place1.rbxl` ile şu an BİREBİR aynı içeriktir (MRNG-061/062
  r3 hali). Hash-doğrulanmış kopyalama ile üretildi, kaynak DEĞİŞMEDİ.
- **Doğrulama:** cold-reopen bu turda TEKRARLANMADI (dosya zaten r3 turunda soğuk açılışla
  doğrulanmıştı, içerik değişmedi — yalnız kopyalandı).

---

## 1. Etki Değerlendirmesi

### Mevcut 0.6 planından NE GEÇERLİ KALIYOR (değişmeden)
- MRNG-060 Art Direction Bible — TAMAMEN GEÇERLİ.
- MRNG-061/062 (dünya + ışık, r3 hali) — KORUNUYOR, yeniden yapılmıyor. Mevcut rotunda ve
  Ember Grove, genişletilmiş dünyanın AÇILIŞ BÖLÜMÜ olarak yeniden kullanılacak (§4). Ember
  karanlık-alan ve PP-farkı-zayıf bulguları **MRNG-062R4** ile kapatılır (§9).
- Donmuş hook sözleşmesi (`HookRegistry`, CONTRACT_VERSION=1) — DEĞİŞMİYOR. `ZONE_ENTER/EXIT_
  TRANSITION` çifti 0.6'da presentation-only olarak BAĞLANABİLİR (§5) — additive, versiyon
  artmaz.
- 0.5 çekirdek sistemleri (RNGEngine, DataService, InventoryService, EquipService, EconomyService,
  ProgressionService, MonetizationService, ZoneService, PityConfig) — DEĞİŞMİYOR bu fazda.

### NE YENİDEN KAPSAMLANDI
- MRNG-065 (UI Art Pass) — HUD/Backpack/Index/Upgrade/Potion-yer-tutucu işini kapsayacak şekilde
  GENİŞLETİLDİ (§9).
- MRNG-066 (UX Polish) — roll-giriş UX'i (§5) buraya taşındı (§9).

### NE 0.7'YE TAŞINIYOR
Bkz. §3 "0.7 Kapsamı" — koridor/çoklu-zone dünyası, zone kilit koşulları, zone-bazlı luck
çarpanları, gerçek Upgrade sistemi (yeni track'ler), gerçek Potion sistemi, yeni ekonomi
dengeleme, yeni schema/migration, yeni DataStore alanları, yeni remote/hook.

### NE DOKUNULMADAN KALIYOR
- Mevcut `Place1.rbxl` (canonical) — bu proposal'ın 0.7 kısmı onaylanmadan hiçbir zone-genişletme
  world-builder/lighting-director çağrısı yapılmaz. (MRNG-062R4 lighting-only bir düzeltmedir,
  §9'a bakınız — bu istisna DEĞİL, zaten onaylı 0.6 Faz A'nın parçasıdır.)
- Mevcut rotunda ve Ember Grove geometrisi/ışığı — silinmez, yeniden inşa edilmez, üzerine
  yazılmaz.
- Mevcut RemoteEvent'ler, `Validators.luau` şemaları, DataStore şeması (`v2`, düzeltildi —
  bkz. §8a başındaki not), ProfileStore yapılandırması.

---

## 2. Temel Koruma Planı

**Branch stratejisi:** tüm 0.7 tasarım/implementasyon çalışması `proposal/0.7-progression-
expansion` dalında (veya onay sonrası açılacak `feature/0.7-*` alt dallarında) yapılır. `main`
yalnız onaylanmış, tamamlanmış, test edilmiş çalışmayı alır. Hiçbir 0.7 gameplay/schema/economy
commit'i doğrudan `main`'e gitmez.

**`.rbxl` çalışma kopyası stratejisi:** 0.7 implementasyonu başladığında (Faz B onayından SONRA),
`Place1_BASELINE_0.6_pre_0.7_proposal_20260722.rbxl`'den türetilen AYRI bir çalışma kopyası
(`Place1_0.7_dev.rbxl`) kullanılır — canonical `Place1.rbxl` üzerinde DOĞRUDAN deneysel çalışma
YAPILMAZ.

**Rollback checkpoint'leri:** her büyük 0.7 alt-görevinden SONRA, aynı boyut+SHA256+mtime+
soğuk-yeniden-açılış disiplini tekrarlanır.

**Kaydet/senkron prosedürü:** hangi Studio penceresinin aktif MCP bağlantısı olduğu kaydetmeden
ÖNCE teyit edilir, kullanıcıya doğru pencere başlığı söylenir (bu oturumda İKİ KEZ session-kimlik
karışıklığı yaşandı, disiplin baştan uygulanır).

**Doğrulama gereksinimleri:** her checkpoint (a) hash-doğrulanmış kopyalama, (b) tamamen yeni bir
Studio sürecinde soğuk-yeniden-açılış, (c) MCP ile yapısal doğrulama gerektirir. Kanıtsız
"tamamlandı" iddiası kabul edilmez (R-12).

---

## 3. Güncellenmiş Sürüm Sınırları (KULLANICI KARARIYLA KESİNLEŞTİ)

### 0.6 kapsamı — KESİN

0.6 şunları İÇEREBİLİR:
- MRNG-062R4: son Ember ışık düzeltmesi + PostFX düzeltmesi.
- Mutasyon asset ve okunabilirlik geçişleri (MRNG-063/064).
- Yeni HUD mimarisi (§6).
- Backpack ve Collection Index yeniden tasarımı.
- Join'de otomatik açılan Roll ekranının kaldırılması.
- HUD butonu + roll istasyonu üzerinden KASITLI roll girişi (§5).
- ZATEN VAR OLAN upgrade track'leri (Luck/RollSpeed/Storage) için TAM FONKSİYONEL Upgrade paneli.
- Mobil ve konsol navigasyonu.
- Kalan VFX, ses, animasyon, kamera, erişilebilirlik, ekran görüntüsü, performans geçişleri.

0.6 şunları İÇERMEMELİDİR:
- Yeni işlevsel zone'lar.
- Zone kilit mantığı.
- Zone luck bonusları.
- Backend gerektiren yeni Upgrade track'leri.
- Fonksiyonel Potion sistemi.
- Şema migration.
- Yeni remote'lar.
- Ekonomi yeniden dengeleme.

### 0.6 HUD kullanılabilirlik kuralları (BAĞLAYICI — yanıltıcı ölü buton YASAK)

| Eleman | 0.6 durumu |
|---|---|
| Backpack | Fonksiyonel |
| Roll | Fonksiyonel |
| Index | Fonksiyonel |
| Upgrade | Yalnız mevcut Luck/RollSpeed/Storage track'leri için fonksiyonel |
| Potions | Görünür-KİLİTLİ, açık "0.7'de geliyor" durumu |
| Shop | Gizli veya kilitli (gerçek ürün yok) |
| Teleport | Gizli veya kilitli (fonksiyonel zone navigasyonu gelene kadar) |
| Rebirth | EKLENMEZ |

**Kural:** kilitli bir özellik ASLA boş, fonksiyonel görünen bir satın-alma/aktivasyon ekranı
AÇMAZ.

### 0.7 kapsamı (YALNIZ TASARIM, implementasyon DEĞİL — Faz B/C kapısı gerekir)

- Genişletilmiş koridor/yol-bazlı dünya ilerlemesi (§4).
- Ek işlevsel zone'lar, zone kilit koşulları, zone-bazlı luck çarpanları (§4).
- Gerçek Upgrade sistemi — yeni track'ler (§7).
- Gerçek Potion sistemi (§8).
- Yeni ekonomi dengelemesi, yeni schema migration (§8a), yeni DataStore alanları, yeni oyun
  sözleşmesi, yeni remote/networking davranışı.

### Açıkça kapsam dışı (0.6 VE ilk 0.7 turunda bile)

- Rebirth sistemi (ayrıca gerekçelendirilip onaylanmadıkça EKLENMEZ).
- Balance/sayısal değer finalizasyonu (Faz B ekonomi incelemesine kadar).
- Referans arayüzlerden asset/ikon/renk/marka/pet/görsel-kimlik KOPYALAMA (§6a).
- Mevcut rotunda/Ember Grove'un silinmesi/üzerine yazılması.
- Robux'un varsayılan zone-kilit-açma yolu olarak kullanılması (§4).

---

## 4. Önerilen Dünya İlerleme Yapısı (kullanıcı düzeltmeleriyle güncellendi)

**Koridor/yol modeli (tasarım, implementasyon DEĞİL):** mevcut `default` zone (rotunda + meydan)
"Ana Kavşak" (Hub) rolünü üstlenir — HER ZAMAN erişilebilir, ana roll istasyonunu ve çekirdek
navigasyonu barındırır. `ember_grove` artık **ilk kilitlenebilir zone**dur — başlangıçtan itibaren
kalıcı olarak açık DEĞİLDİR (önceki taslaktaki "her zaman erişilebilir" varsayımı kullanıcı
tarafından DÜZELTİLDİ). Yeni zone'lar mevcut `ZoneBridge` tekniğinin DEVAMI olarak, mevcut
dünyanın DIŞINA inşa edilir — mevcut geometri asla taşınmaz/yeniden boyutlandırılmaz.

**Zone dizisi (KESİNLEŞMİŞ SIRA, sayı/isim HENÜZ NİHAİ DEĞİL):**

| Sıra | Zone | Rol | Kilit durumu |
|---|---|---|---|
| 1 | Ana Kavşak (`default`) | Başlangıç hub'ı, HER ZAMAN erişilebilir, ana roll istasyonu + çekirdek navigasyon | Kilitsiz |
| 2 | Ember Grove | İlk KİLİTLENEBİLİR zone | Düşük-sürtünmeli erken ilerleme koşulu (kesin sayı Faz B ekonomi incelemesinde) |
| 3 | Future Zone A | İsim/tema AYRI tasarım görevi gerektirir | Zone A/B tasarım görevinde belirlenir |
| 4 | Future Zone B | İsim/tema AYRI tasarım görevi gerektirir | Zone A/B tasarım görevinde belirlenir |
| 5+ | Ek gelecek zone'lar | — | Artan eşikler |

**Zone kilit-açma felsefesi (kullanıcı kararı, BAĞLAYICI):**
- Zone kilitleri, bir kez kazanıldığında KALICIDIR (geri alınmaz, yeniden kilitlenmez).
- Erken zone'lar şu ölçütleri vurgular: roll sayısı, koleksiyon keşifleri, basit bir hedefin
  tamamlanması.
- Sonraki zone'lar şunları BİRLEŞTİREBİLİR: önceki-zone koleksiyon ilerlemesi, Shards, Luck
  seviyesi, ilerleme kilometre taşları.
- Robux, VARSAYILAN zone-kilit-açma yolu olarak KULLANILMAZ.
- Sayısal gereksinimler Faz B ekonomi incelemesinden ÖNCE finalize EDİLMEZ.

**Erken zone'ların değersizleşmesini önleme yöntemi (değişmedi):** her zone'un mutasyon havuzu
KENDİNE ÖZGÜ kalır (mevcut `ZoneConfig.enabledMutationIds` deseni) — Collection Index %100 hedefi
erken zone'ları doğal olarak canlı tutar; yeni bir "zorla ziyaret et" mekanizması İCAT EDİLMEZ.
Rarity kodu zone-bağımsızdır (§2 Art Direction Bible) — erken-zone nadir bulguların sosyal
ağırlığı AZALMAZ.

**Luck-modifier modeli (kullanıcı kararıyla netleşen gereksinimler):**
- MEVCUT LuckMath/`RNGShared`/`RNGEngine` mimarisi yeniden kullanılır — YENİ bir RNG motoru İCAT
  EDİLMEZ.
- Gösterilen odds = gerçek odds HER ZAMAN korunur (ADR-005) — zone bonusu UI'da her zaman
  GÖRÜNÜR.
- Zone bonusları AZALAN GETİRİ ve SERT ÜST SINIR kullanmalıdır (mevcut LuckMath deseni).
- Zone bonusları, Potion ve Upgrade Luck ile SAF ÇARPIMSAL biçimde BİRLEŞTİRİLMEZ — kontrollü,
  üst-sınırlı tek bir formül gerekir (Faz B ekonomi incelemesi).
- Erken zone'lar KENDİNE ÖZGÜ mutasyon havuzlarını KORUR.
- Sonraki zone'lar, erken-zone koleksiyonlarını VARSAYILAN olarak başka yerden elde edilebilir hale
  GETİRMEZ.

---

## 5. Roll-Giriş UX Akışı — ONAYLANDI (0.6 kapsamında)

**Mevcut davranış (kod okundu, gerçek durum):** `MutationRollUI` (ScreenGui) `ResetOnSpawn=false`
ile oluşturulur ve Roll butonu dahil TÜM panel kalıcı olarak sol üstte görünür durumdadır — ayrı
bir "reveal overlay" YOKTUR. Roll YALNIZ butona tıklanarak `RollRequest` remote'u üzerinden
tetiklenir; fiziksel roll istasyonu (MRNG-061) şu an HİÇBİR gameplay tetikleyicisine BAĞLI DEĞİL.

**Onaylanan yeni akış:**
1. Oyuncu spawn olur, dünyayı doğrudan görür — dominant bir Roll ekranı OTOMATİK AÇILMAZ. HUD
   dünya görünürlüğünü ENGELLEMEYECEK şekilde yüklenir.
2. Alt-orta HUD Roll butonu mevcut roll akışını başlatır.
3. Roll istasyonu AYRICA bir `ProximityPrompt` alır — her iki etkileşim yolu da AYNI mevcut
   `RollRequest` sözleşmesini kullanır. Yeni remote, yeni Validator şeması veya yeni RNG davranışı
   EKLENMEZ/DEĞİŞTİRİLMEZ.
4. Reveal overlay YALNIZ kasıtlı bir oyuncu eyleminden sonra görünür.
5. Reveal sonrası oyuncu dünyaya TEMİZ döner.

**Hook wiring onayı (koşullu):** halihazırda rezerve edilmiş `ZONE_ENTER_TRANSITION` ve
`ZONE_EXIT_TRANSITION` hook'ları 0.6'da görsel HUD geçişleri için BAĞLANABİLİR, şu koşullarla:
- Hiçbir hook ID'si eklenmez, kaldırılmaz, yeniden adlandırılmaz veya yeniden yorumlanmaz.
- `HookRegistry.CONTRACT_VERSION` DEĞİŞMEZ.
- Bağlama yalnız sunum amaçlıdır (presentation-only) — gameplay/ekonomi/schema etkisi YOKTUR.

---

## 6. HUD ve Panel Mimarisi (kullanılabilirlik kuralları §3 ile güncellendi)

Tüm elemanlar §2 Art Direction Bible'daki faceted/kesik-köşe dilini takip eder.

### Sol taraf — birincil para birimleri/ilerleme kaynakları (FONKSİYONEL)
- Shards (mevcut veri, `EconomyService`).
- Luck/RollSpeed/Storage seviyeleri (mevcut veri, `ProgressionService`) — büyük, kolay okunur
  ikon+sayı formatı (§6a).

### Sağ taraf — dikey hızlı-erişim butonları
- Shop — **GİZLİ veya KİLİTLİ** (gerçek ürün akışı yok; §3 kuralı).
- Index — **FONKSİYONEL** (mevcut Collection Index verisi, yeniden tasarlanmış panel).
- Teleport — **GİZLİ veya KİLİTLİ** (fonksiyonel zone navigasyonu gelene kadar; §3 kuralı).
- Potions — **GÖRÜNÜR-KİLİTLİ**, açık "0.7'de geliyor" durumu (§3 kuralı).
- Upgrades — **FONKSİYONEL, yalnız mevcut 3 track için** (Luck/RollSpeed/Storage); 0.7'de
  eklenecek track'ler KİLİTLİ kart olarak görünür.
- Rebirth: **EKLENMEZ.**

### Alt orta — birincil döngü eylemleri (FONKSİYONEL)
- Backpack/Envanter (mevcut `InventoryService` verisi).
- Roll (§5).
- Upgrade (hızlı erişim; tam panel sağ-taraf butonuyla da açılır).

### Üst orta — hafif bağlamsal bilgi
- Mevcut zone (§5'teki koşullu hook-bağlama onayına bağlı).
- Aktif potion süresi (0.7'ye kadar boş/gizli — arka uç yok).
- Pity ilerlemesi (mevcut `PityConfig` verisi).
- İzlenen hedef (mevcut `DailyController` verisi).
- Geçici roll durumu.

**Kalıcı dağınıklık önleme ilkesi:** üst-orta şerit yalnız AKTİF olan bilgiyi gösterir.

### Büyük paneller (tasarım, implementasyon değil)
- **Backpack:** FONKSİYONEL — kart-ızgara düzeni, rarity kenarlık rengi, equip/salvage KORUNUR.
- **Collection Index:** FONKSİYONEL — ızgara düzeni, "???" gizleme KORUNUR.
- **Upgrade:** FONKSİYONEL mevcut 3 track + 0.7 için KİLİTLİ kart yer tutucuları.
- **Potions:** TAMAMEN kilitli/"0.7'de geliyor" durumu, boş fonksiyonel ekran AÇILMAZ.
- **Teleport/Shop:** 0.6'da gizli veya kilitli (§3).

Tüm paneller mobil (dokunma ≥44px) ve konsol (mevcut `GamepadController` deseni) ile uyumlu
tasarlanır — YENİ bir input sistemi İCAT EDİLMEZ.

---

## 6a. Kullanıcı Referans-UI Netleştirmesi (doğrudan kullanıcı açıklaması)

Önceki turda yüklenen referans görseller bu oturumda erişilebilir değildi (kullanıcı tarafça
görülüyordu, ancak modele iletilmedi). Kullanıcı bunu doğrulayıp §6'yı yazılı bir açıklamayla
netleştirdi. Bu bölüm o açıklamayı doğrudan kullanıcı talimatı olarak kayda geçirir; §6'nın
üstüne YENİ bir tasarım katmanı EKLEMEZ, yalnızca §6'daki elemanların YAPISAL karakterini
netleştirir.

**Yapısal olarak benimsenecek özellikler** (referans arayüzlerden, yalnızca strüktürel ilham):
- Sol tarafta büyük, kolay okunur sayaç grupları.
- Sağda dikey hızlı-erişim menüsü.
- Altta-ortada büyük, birincil-döngü butonları.
- Kalın kontur/outline tipografi ve okunaklı ikonografi.
- Mobil-öncelikli dokunma hedefleri (≥44px).
- Panel arka planlarının dünyadan görsel olarak net ayrışması.
- Büyük panel açıkken isteğe bağlı arka plan bulanıklaştırması (world blur).
- Görsel envanter/index ızgaraları.
- Genel "güçlü, ticari Roblox-simulator netliği" hissi.

**Kopyalanmayacaklar (açık kullanıcı kısıtı):** referans arayüzlerin tam ikonları, evcil
hayvan/karakter varlıkları, renk paleti, marka/logo öğeleri, tipografi tedavisi, buton şekilleri,
piksel-piksel yerleşimler.

**Mutation RNG kimliğine çeviri zorunluluğu:** yukarıdaki yapısal özellikler yalnızca MRNG-060
Art Direction Bible'ın onaylı diliyle uygulanabilir — faceted/kesik-köşe çerçeveler, kristal-kesim
ikon kapları, kanonik rarity-renk vurguları, Specimen Ring, Facet Seam, Catalogue Mark, ölçülü
müze/galeri-kabini sunumu.

**Kapsam notu:** bu netleştirme §6'yı DEĞİŞTİRMEZ, yalnız onun yorumunu bağlar.

---

## 7. Upgrade Sistemi Tasarım Taslağı (implementasyon DEĞİL, yön ONAYLANDI)

**Mevcut durum (önemli):** Luck/RollSpeed/Storage ZATEN VAR (`EconomyConfig.UPGRADES`,
`ProgressionService`). 0.7 bu ÜÇÜNÜ yeniden İCAT ETMEZ ve YENİDEN İNŞA ETMEZ — 0.6'da bunlar
zaten TAM FONKSİYONEL bir panelde sunulur (§3/§6).

**Onaylanan 0.7 aday track'leri:**

| Track | Amaç | Kısıt |
|---|---|---|
| Luck (MEVCUT) | Rarity olasılık artışı | Değişmiyor |
| RollSpeed (MEVCUT) | Roll bekleme süresini azaltır | Değişmiyor |
| Storage (MEVCUT) | Envanter kapasitesi | Değişmiyor |
| Shard Gain | Roll başına Shard çarpanı | YÜKSEK risk (kendi kendini büyütme) — Faz B ekonomi incelemesi ZORUNLU |
| Potion Duration | Potion süresini uzatır | Potion sistemi (§8) OLMADAN anlamsız — Potion'dan SONRA |
| Potion Strength | Potion gücünü artırır | Potion sistemi (§8) OLMADAN anlamsız — Potion'dan SONRA |
| Auto-Roll Eligibility | Auto-roll hakkı | **ERTELENDİ 0.8+ (kullanıcı kararı, 2026-07-22)** — `FeatureFlags.AUTO_ROLL_ENABLED` AYRI onay gerektirir, 0.7'de hiçbir tasarım/ekonomi işi yapılmaz |
| Zone Progression Support (SINIRLI) | Zone kilit eşiklerini HAFİFLETİR, BYPASS ETMEZ | **ERTELENDİ 0.8+ (kullanıcı kararı, 2026-07-22)** — kalıcı zone-unlock koşullarını trivialize etme riski, 0.7'de değerlendirilmez |

**Ortak tasarım kuralı:** her yeni track, MEVCUT `EconomyConfig.UPGRADES` desenini (baseCost,
growth, maxLevel) TAKİP EDER — uyumlu değilse ayrı bir tasarım notu gerekir. Kesin maliyetler,
büyüme eğrileri ve seviye sınırları Faz B ekonomi incelemesini gerektirir.

---

## 8. Potion Sistemi Tasarım Taslağı (implementasyon DEĞİL, yön ONAYLANDI — düzeltmelerle)

**Mevcut durum:** Potion sistemi ŞU AN HİÇ YOK.

**Onaylanan ilk tur kategoriler (kullanıcı kararı, 2026-07-22 — Discovery Potion listeden
ÇIKARILDI):** Luck Potion, Roll Speed Potion, Shard Gain Potion — YALNIZ bu üçü. **Discovery
Potion ERTELENDİ** — ayrı bir tasarım turu, tam matematiksel etki + gösterilen-odds davranışı +
zone-özel havuz etkileşimi + yinelenen/keşfedilmemiş mutasyon davranışı + pity etkileşimi +
ekonomi/exploit riski tanımlamadan onaylanmaz (bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md` §6).
**Zone-spesifik potion'lar da ilk implementasyonda EKLENMEZ**, ayrı ürün kararı gerektirir.

**Bağlayıcı kurallar (kullanıcı düzeltmeleri dahil):**
- Sunucu-yetkili verilme (grant) ve aktivasyon; client yalnız NİYET gönderir.
- Aynı potion tipi GÜÇ ÇARPMAZ, SÜREYİ UZATIR.
- Süre uzatmanın YAPILANDIRILABİLİR bir üst sınırı OLMALIDIR.
- Farklı potion tipleri AYNI ANDA aktif olabilir.
- Aktif zamanlayıcılar sunucu-üretimli `expiresAt` kullanır.
- Zamanlayıcılar oyuncu ÇIKIŞ YAPSA BİLE devam eder (duraklamaz).
- Aktif etkiler REJOIN'DE HAYATTA KALIR.
- Tüm etkin odds'lar HER ZAMAN görünür ve doğru kalır (ADR-005).
- Potion, Zone, Upgrade ve Pity etkileri TEK, DENETLENEBİLİR bir hesaplama hattından (pipeline)
  geçmelidir — dağınık, birbirinden bağımsız çarpan uygulamaları YASAK.

**Anti-exploit düzeltmesi (BAĞLAYICI):** ProcessReceipt idempotency deseni GENEL potion
anti-exploit çözümü olarak TANIMLANAMAZ — bu desen YALNIZ Developer Product satın alımlarına
uygulanır. Günlük ödül, düşüş (drop) ve hedef-tabanlı potion kaynakları KENDİ sunucu-yetkili
verilme doğrulamasını ve tekrar-önleme (duplication protection) mekanizmasını gerektirir —
ayrı ayrı tasarlanmalıdır (Faz B/C kapsamı).

**DataStore/schema etkileri:** bkz. §8a — tek bir alan yeterli DEĞİLDİR, tam bir şema denetimi
gerekir.

**Bu bölümde HİÇBİR kod, remote, schema alanı veya ekonomi değeri YAZILMADI/EKLENMEDİ** — yalnız
tasarım.

---

## 8a. Şema Düzeltmesi (Kullanıcı Kararı — Bağlayıcı)

Bu proposal'ın önceki taslağındaki "0.7 yalnız TEK yeni profil alanı gerektirir" (`activePotions`)
ifadesi kullanıcı tarafından REDDEDİLDİ. İmplementasyondan ÖNCE gerçek bir profil-şema DENETİMİ
yapılmalıdır (Faz B kapsamında).

**Düzeltme (2026-07-22, kullanıcı kararı — repo kanıtıyla teyit edildi):** `Migrations.
CURRENT_VERSION = 2` (`Migrations.luau:15`, git log ile doğrulandı — bu dosyaya `f8c9ba8`'den
sonra dokunulmadı), bu yüzden gerçek migration **v2→v3**'tür, aşağıdaki "v4→v5" referansları
tarihsel taslak metni olarak kalır ama artık geçersizdir — güncel spec `19_0_7_SCHEMA_V3_SPEC.md`.

**Muhtemel v2→v3 migration, EN AZINDAN şu alanları gerektirir:**
- `unlockedZones` — kalıcı zone kilit-açma durumu (§4).
- `potionInventory` — kullanılmamış/edinilmiş potion envanteri (§8).
- `activePotions` — aktif, sunucu-yetkili `expiresAt` zamanlayıcıları (§8).

**Ayrıca denetlenmesi gereken:** yeni Upgrade track'lerinin (§7) mevcut ilerleme yapısını
(`EconomyConfig.UPGRADES` şekli) belirsizlik olmadan güvenle yeniden kullanıp kullanamayacağı.
Yalnız mevcut yapı bunları temsil edemiyorsa EK bir migration alanı eklenir.

**Migration gereksinimleri (CLAUDE.md güvenlik istisnası — kısayol YOK):**
- Gerçek v2→v3 migration (düzeltildi — bkz. §8a başındaki not).
- Fixture testleri.
- İdempotent migration (birden çok kez çalıştırılsa bile güvenli).
- Tüm mevcut profil verisinin KORUNMASI.
- Bozuk/eksik opsiyonel-alan işleme.
- Envanter ve aktif-etki doğrulaması.
- Rollback dokümantasyonu.

**Şema, bu denetim incelenip onaylanmadan implement edilmez veya finalize edilmez.**

---

## 9. Faz A — 0.6 Tamamlama (ONAYLI MRNG NUMARALANDIRMASI, kullanıcı kararı)

Mevcut MRNG-063–074 numaralandırması KORUNUR — ikinci, rakip bir numaralandırma sistemi
OLUŞTURULMAZ.

1. **MRNG-062R4** — Final Ember okunabilirlik ve PostFX düzeltmesi.
2. **MRNG-063** — Mutation Asset Pass.
3. **MRNG-064** — Character Readability Pass.
4. **MRNG-065** — Expanded UI Art Pass.
5. **MRNG-066** — Expanded UX Polish and Roll-Entry Pass.
6. **MRNG-067** — Mobile / Console Presentation Pass.
7. **MRNG-068** — Animation Pass.
8. **MRNG-069** — VFX Pass.
9. **MRNG-070** — Audio Pass.
10. **MRNG-071** — Camera / Game-Feel Pass.
11. **MRNG-072** — Accessibility Pass.
12. **MRNG-073** — Screenshot / Thumbnail Readiness.
13. **MRNG-074** — Final Performance Regression.

### MRNG-065 genişletilmiş kapsam
- Her zaman görünür HUD.
- Sol taraf kaynak sayaçları.
- Sağ taraf hızlı-erişim navigasyonu.
- Alt-orta Backpack/Roll/Upgrade eylemleri.
- Backpack yeniden tasarımı.
- Collection Index yeniden tasarımı.
- Fonksiyonel mevcut Upgrade track'leri.
- Görünür-kilitli Potions girişi.
- Faceted/chamfered Mutation RNG görsel dili.
- Simülatör-tarzı gökkuşağı dağınıklığı OLMADAN rarity-renkli vurgular.

### MRNG-066 genişletilmiş kapsam
- Join'de otomatik Roll ekranının kaldırılması.
- Roll-buton akışı.
- Roll istasyonu ProximityPrompt.
- Panel açma/kapama davranışı.
- Arka plan bulanıklaştırma kuralları.
- Güvenli kilitli-özellik mesajlaşması.
- Join sonrası anında dünya görünürlüğü.
- Reveal sonrası dünyaya temiz dönüş.

**Onay kapısı:** Faz A'nın tamamı bittiğinde standart 0.6 final QA (değişmedi).

---

## Faz B — 0.7 Tasarım Detaylandırma (implementasyon HENÜZ değil, AYRI onay gerekir)

1. Future Zone A/B tam tasarım dokümanı (isim, tema, kesin kilit eşiği, mutasyon ailesi).
2. Ekonomi inceleme görevi: zone-luck-çarpanı + potion-çarpanı + upgrade-çarpanı birleşim
   formülü, tüm kesin sayılar (bu proposal'da DEĞİL, burada belirlenir).
3. §8a'daki tam şema denetimi + v2→v3 migration tasarımı + fixture test planı.
4. **Onay kapısı:** kullanıcı Faz B çıktısını (kesin sayılar dahil) AYRICA onaylar.

## Faz C — 0.7 İmplementasyon (yalnız Faz B onayından SONRA)

1. Şema migration (v2→v3) + fixture testleri.
2. Yeni zone geometrisi (mevcut rotunda/Ember Grove'a DOKUNMADAN, yalnız EKLEME).
3. Zone kilit mantığı (+ Validators şeması + fuzz test, yeni remote gerekiyorsa threat-model
   satırı ZORUNLU).
4. Upgrade sistemi genişletmesi.
5. Potion sistemi (servis + schema + remote + UI + idempotency/rejoin testleri).
6. **Onay kapısı:** her alt-adımdan sonra checkpoint + kullanıcı incelemesi.

**Bağımlılıklar:** Potion sistemi → Potion upgrade track'leri. Zone kilit mantığı → zone-luck
ekonomi incelemesi. Faz A HUD mimarisi → tüm 0.7 panelleri AYNI temel üzerine inşa edilir.

---

## 10. Risk Analizi (güncellendi)

| Risk kategorisi | Değerlendirme | Azaltma |
|---|---|---|
| DataStore/şema riski | YÜKSEK — §8a düzeltmesiyle en az 3 yeni alan (`unlockedZones`, `potionInventory`, `activePotions`) + olası upgrade-yapısı uyuşmazlığı doğrulanmalı | Faz B'de tam şema denetimi ZORUNLU; gerçek v2→v3 migration + fixture testi, kısayol YOK |
| Ekonomi enflasyonu | YÜKSEK — zone-çarpanı + potion-çarpanı + Shard Gain upgrade'i BİRLEŞTİĞİNDE kontrolsüz büyüme riski | Faz B ekonomi inceleme görevi ZORUNLU; tek denetlenebilir hesaplama hattı (§8); gösterilen-odds=gerçek-odds her çarpan için sınanır |
| UI dağınıklığı | ORTA — 0.6'da kilitli/gizli kurallarla (§3) azaltıldı | §2 Art Direction Bible + §6 "yalnız aktif bilgi" ilkesi + art-director incelemesi |
| Mobil performans | DÜŞÜK-ORTA | Mevcut performans-bütçe disiplini, her yeni zone için ayrı ölçüm |
| Kapsam genişlemesi | YÜKSEK (bu proposal'ın kendisi bunun kanıtı) | 0.6/0.7 sınırı KESİN çizildi (§3), Faz B/C kapıları kullanıcı onayı gerektirir |
| Rollback başarısızlığı | DÜŞÜK — hash-doğrulanmış checkpoint disiplini bu oturumda 3 kez kanıtlandı | §2'deki disiplin 0.7 boyunca sürdürülür |
| Donmuş sözleşmelerin geçersiz kılınması | DÜŞÜK — hiçbir mevcut hook ID'si kaldırılmıyor/yeniden adlandırılmıyor | HOOK_CONTRACT.md additive-versiyonlama kuralı aynen uygulanır |
| Potion anti-exploit boşluğu (YENİ) | ORTA — ProcessReceipt yalnız Developer Product'ları kapsar, diğer kaynaklar (günlük ödül/drop) ayrı doğrulama gerektirir | Faz C'de her potion kaynağı için ayrı sunucu-yetkili grant-doğrulama + tekrar-önleme tasarlanır |

---

## Onay Durumu (2026-07-22)

Dört onay kararı ÇÖZÜLDÜ:
1. **0.6/0.7 sınırı:** ONAYLANDI, düzeltmelerle (§3 — HUD kullanılabilirlik kuralları eklendi).
2. **Roll-giriş UX'i:** ONAYLANDI, 0.6 kapsamında (§5).
3. **Faz A MRNG numaralandırması:** ONAYLANDI (§9 — MRNG-062R4 ile MRNG-063–074 arası, mevcut
   numaralandırma korunarak).
4. **Genel 0.7 yönü:** YÖN olarak ONAYLANDI, implementasyon YETKİSİ DEĞİL (§4/§7/§8, düzeltmelerle:
   Ember Grove artık ilk kilitlenebilir zone; zone kilit felsefesi kalıcı-kazanım; luck modeli
   azalan-getiri+üst-sınır+non-çarpımsal birleşim; Potion kuralları genişletildi; §8a şema
   düzeltmesi).

**0.7 implementasyonu YETKİLENDİRİLMEMİŞTİR.** Zone, potion sistemi, yeni upgrade track'leri,
migration, remote veya ekonomi değişikliği YAPILMAZ — 0.6 kapanana ve Faz B tasarım/ekonomi/şema
kapısı AYRICA onaylanana kadar.

### Onay Sonrası Gerekli Adımlar
1. Bu belgenin güncellenmesi — TAMAMLANDI (bu commit).
2. §6a referans-UI netleştirmesi ve §8a şema-risk analizi eklendi — TAMAMLANDI.
3. `proposal/0.7-progression-expansion` dalına commit+push — bu adımda yapılıyor.
4. `main` karşı tam dal diff'i sağlanır (yalnız bu belge — planlama/dokümantasyon).
5. Diff'in yalnız planlama/dokümantasyon değişikliği içerdiği doğrulanır.
6. Doğrulama sonrası: yalnız onaylanmış planlama belgesi `main`'e merge edilir.
7. `proposal/0.7-progression-expansion`'dan hiçbir gameplay, dünya, `.rbxl`, şema, ekonomi veya
   kaynak-kod implementasyonu merge EDİLMEZ (branch'te zaten yok — bkz. diff doğrulaması).
8. 0.6, **MRNG-062R4** ile devam eder.
9. MRNG-062R4 sonrası, MRNG-063 başlamadan önce final ışık incelemesi için DURULUR.
