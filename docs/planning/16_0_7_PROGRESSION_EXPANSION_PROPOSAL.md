# 16. 0.7 Progression Expansion — Planning-Only Proposal

Statü: **TASLAK — kullanıcı onayı bekliyor.** Bu belge yalnız plandır. Hiçbir `src/` dosyası,
Studio dünyası, DataStore şeması, remote, hook veya ekonomi değeri bu belgeyle DEĞİŞTİRİLMEDİ.
Branch: `proposal/0.7-progression-expansion` (main DEĞİL). Bu belge onaylanmadan hiçbir
implementasyon başlamaz.

Bu belge gerçek koda dayanır — icat edilmiş varsayım değil: `RarityConfig.luau` (5 katman),
`ZoneConfig.luau` (2 zone, XZ-kutu tespiti), `EconomyConfig`/`ProgressionService` (Luck/RollSpeed/
Storage ZATEN VAR), `PityConfig` (pity ZATEN VAR), `HOOK_CONTRACT.md` (18 donmuş ID),
`FeatureFlags.luau` (auto-roll yapısal olarak KAPALI), `UIController.luau` (mevcut tek-panel UI).

**Not — yüklenen referans görseller:** Bu oturumda ekli görsel bulamadım (mesajda referans
verildi ama dosya eklentisi görünmüyor). Bu belge, kullanıcının HUD/panel için verdiği DETAYLI
YAZILI spesifikasyonu (Sol/Sağ/Alt/Üst yerleşim, spesifik butonlar) temel alır. Görseller ayrıca
paylaşılırsa yapısal ilham olarak (asset/ikon/renk/marka KOPYALAMADAN) sonraki bir turda
değerlendirilebilir.

---

## 0. Koruma Altyapısı (bu belgeyle BİRLİKTE, ayrı işlem olarak yapıldı)

- **Branch:** `proposal/0.7-progression-expansion`, `main`'den ayrıldı, `main`'e commit/push
  YAPILMADI.
- **Korunan temel commit:** `6f90b3b9ecfa44c9d1b3ecc0a7305f6858251055` (main, "MRNG-061/062 r3:
  targeted revision on 6 user-flagged issues, checkpoint+screenshots").
- **Korunan temel `.rbxl`:** `D:\MutationRNG\builds\Place1_BASELINE_0.6_pre_0.7_proposal_20260722.rbxl`
  — boyut=216205 bayt, SHA256=`A4DAD277A33703B7BFF03866BDB8FC98043E0F7D791CD0F5FEAE11C3912563E0`,
  mtime=2026-07-22 02:33:32. Bu, canonical `Place1.rbxl` ile şu an BİREBİR aynı içeriktir (MRNG-061/062
  r3'ün onaylı/onaya-yakın hali). Hash-doğrulanmış kopyalama ile üretildi, kaynak DEĞİŞMEDİ.
  Mevcut `builds/Place1_v0_6_after_062_r3.rbxl` checkpoint'i de aynı içeriği taşıyor — bu yeni
  dosya, adından da anlaşılacağı gibi özellikle bu teklif turu için "dokunulmaz temel" olarak
  ayrıca etiketlendi.
- **Doğrulama:** cold-reopen bu turda TEKRARLANMADI (dosya zaten r3 turunda soğuk açılışla
  doğrulanmıştı, içerik değişmedi — yalnız kopyalandı).

---

## 1. Etki Değerlendirmesi

### Mevcut 0.6 planından NE GEÇERLİ KALIYOR (değişmeden)
- MRNG-060 Art Direction Bible (kuzey yıldızı, imza şekil dili, motifler, renk/malzeme kuralları) —
  TAMAMEN GEÇERLİ, 0.7'nin genişletilmiş dünyası da AYNI dili kullanacak.
- MRNG-061/062 (dünya + ışık, r3 hali) — KORUNUYOR, yeniden yapılmıyor. Mevcut rotunda ve
  Ember Grove, genişletilmiş dünyanın AÇILIŞ BÖLÜMÜ olarak yeniden kullanılacak (aşağı bakınız §4).
  Ember karanlık-alan ve PP-farkı-zayıf bulguları hâlâ AÇIK — bu proposal onaylanırsa bile o iki
  bulgu ayrı, küçük bir 0.6 görev olarak (aşağıdaki §3'te tanımlanan sınırlar içinde) kapatılabilir.
- Donmuş hook sözleşmesi (`HookRegistry`, CONTRACT_VERSION=1) — DEĞİŞMİYOR. Yeni hook ID'leri
  gerekiyorsa additive olarak (mevcut sürüm numarası artmadan) 0.7'de eklenir, mevcut 18 ID
  BOZULMAZ.
- 0.5 çekirdek sistemleri (RNGEngine, DataService, InventoryService, EquipService, EconomyService,
  ProgressionService, MonetizationService, ZoneService, PityConfig) — DEĞİŞMİYOR bu fazda.

### NE YENİDEN KAPSAMLANMALI
- MRNG-063 (Mutation Asset Pass) ve MRNG-064 (Character Readability) — orijinal 0.6 sırasında
  hemen sonraki adımdı; bu proposal onaylanırsa bu ikisi ERTELENMEZ ama HUD/roll-akışı
  değişiklikleri (§5, §6) MRNG-065 (UI Art Pass) ile aynı anda ele alınacağından, 0.6 pass sırası
  (`docs/planning/15_0_6_EXECUTION_ORDER.md`) HUD/UX işini MRNG-065'in kapsamına GENİŞLETİR —
  numaralandırma değişmez, yalnız MRNG-065'in içeriği zenginleşir (bkz. §3).
- MRNG-066 (UX Polish) — roll-giriş akışı (§6) buraya taşınabilir veya MRNG-065 ile birleştirilebilir;
  kesin görev sınırı kullanıcı onayıyla netleşir.

### NE 0.7'YE TAŞINIYOR
Bkz. §3 "0.7 Kapsamı" — koridor/çoklu-zone dünyası, zone kilit koşulları, zone-bazlı luck/ödül
çarpanları, gerçek Upgrade sistemi (yeni track'ler), gerçek Potion sistemi, yeni ekonomi
dengeleme, yeni schema/migration, yeni DataStore alanları, yeni remote/hook.

### NE DOKUNULMADAN KALIYOR
- Mevcut `Place1.rbxl` (canonical) — bu proposal onaylanmadan HİÇBİR world-builder/lighting-director
  çağrısı yapılmaz.
- Mevcut rotunda ve Ember Grove geometrisi/ışığı — silinmez, yeniden inşa edilmez, üzerine
  yazılmaz.
- Mevcut RemoteEvent'ler, `Validators.luau` şemaları, DataStore şeması (`v4`), ProfileStore yapılandırması.

---

## 2. Temel Koruma Planı

**Branch stratejisi:** tüm 0.7 tasarım/implementasyon çalışması `proposal/0.7-progression-expansion`
dalında (veya onay sonrası açılacak `feature/0.7-*` alt dallarında) yapılır. `main` yalnız
onaylanmış, tamamlanmış, test edilmiş çalışmayı alır — tıpkı mevcut disiplin gibi (ADR-017), ama
0.7 için EK olarak: hiçbir 0.7 commit'i doğrudan `main`'e gitmez, her zaman bir PR/merge adımından
geçer (kullanıcı onayı = merge onayı).

**`.rbxl` çalışma kopyası stratejisi:** 0.7 implementasyonu başladığında (bu proposal onaylandıktan
SONRA), `Place1_BASELINE_0.6_pre_0.7_proposal_20260722.rbxl`'den türetilen AYRI bir çalışma
kopyası (`Place1_0.7_dev.rbxl` gibi) kullanılır — canonical `Place1.rbxl` üzerinde DOĞRUDAN
deneysel çalışma YAPILMAZ. Yalnız kullanıcı "bu artık yeni canonical" dediğinde, aynı
hash-doğrulanmış kopyalama disipliniyle (bu oturumda defalarca kullanılan desen) resmi hale
getirilir.

**Rollback checkpoint'leri:** her büyük 0.7 alt-görevinden (yeni zone iskeleti, upgrade sistemi,
potion sistemi, HUD implementasyonu) SONRA, aynı boyut+SHA256+mtime+soğuk-yeniden-açılış
disiplini (bu oturumda 3 kez uygulandı) tekrarlanır. Her checkpoint dosya adında görev/tarih
etiketi taşır (örn. `Place1_0.7_after_zone2_20260801.rbxl`).

**Kaydet/senkron prosedürü:** file-backed Studio oturumunda kullanıcı Ctrl+S yapar (bu oturumda
öğrenilen kritik ders: HANGİ Studio penceresinin aktif MCP bağlantısı olduğu ÖNCEDEN teyit
edilir, kaydetmeden önce kullanıcıya doğru pencere başlığı söylenir — bu oturumda İKİ KEZ
session-kimlik karışıklığı yaşandı, ikisi de bulunup düzeltildi, ama disiplin şimdi baştan
uygulanacak).

**Doğrulama gereksinimleri:** her checkpoint (a) hash-doğrulanmış kopyalama, (b) tamamen yeni bir
Studio sürecinde soğuk-yeniden-açılış, (c) MCP ile yapısal doğrulama (parça sayıları, kritik
nesnelerin varlığı, kod-tarafı sözleşmelerin — EmberGroveZone benzeri — bozulmadığı) gerektirir.
Kanıtsız "tamamlandı" iddiası kabul edilmez (R-12).

---

## 3. Güncellenmiş Sürüm Sınırları

### 0.6 kapsamı (KESIN, bu proposal ile GENİŞLEMEZ — yalnız MEVCUT pass'lerin içeriği netleşir)

0.6, yeni çekirdek ilerleme/ekonomi/şema/oyun-mantığı sistemi GEREKTİRMEYEN işi kapsar:

- Mevcut görsel dünyayı (rotunda + Ember Grove) korumak ve bitirmek (kalan MRNG-061/062 açık
  bulguları: Ember karanlık alanlar, PP farkı zayıflığı — küçük, hedefli bir düzeltme turu olarak,
  YENİ geometri/zone EKLEMEDEN).
- HUD yapısını iyileştirmek (§6/§7 — mevcut veriyle: Shards, Luck/RollSpeed/Storage seviyeleri,
  Pity, Günlük Görev — YENİ veri alanı İCAT ETMEDEN).
- Backpack ve Index sunumunu yeniden tasarlamak (mevcut `InventoryService`/`collectionDiscovered`
  verisiyle, yeni schema alanı EKLEMEDEN).
- Roll'u otomatik-açılan bir ekrandan KASITLI bir eyleme çevirmek (§6 — mevcut `RollRequest`
  remote'unu YENİDEN KULLANARAK, yeni remote EKLEMEDEN).
- Upgrade ve Potion için GÖRSEL yer tutucu/kilitli giriş noktaları (yalnız faydalıysa) — arka uç
  YOKSA "yakında" durumunda, ASLA çalışıyormuş gibi göstermeden.
- Navigasyon ve mobil/konsol sunumunu iyileştirmek.
- Mutasyon asset'leri, VFX, ses, animasyon, kamera, erişilebilirlik, sunum cilası (MRNG-063,
  064, 067-074 — orijinal plan sırası korunur).

**0.6 KESİN SINIRI (değişmedi):** yeni çekirdek ilerleme sistemi yok, yeni zone yok, yeni remote
yok, yeni schema/DataStore alanı yok, yeni ekonomi dengelemesi yok.

### 0.7 kapsamı (bu proposal'ın asıl konusu — YALNIZ TASARIM, implementasyon DEĞİL)

- Genişletilmiş koridor/yol-bazlı dünya ilerlemesi (§4).
- Ek işlevsel zone'lar, zone kilit koşulları, zone-bazlı luck/ödül çarpanları (§4).
- Gerçek Upgrade sistemi — yeni track'ler (§7).
- Gerçek Potion sistemi (§8).
- Yeni ekonomi dengelemesi, yeni schema migration, yeni DataStore alanları, yeni oyun sözleşmesi,
  yeni remote/networking davranışı.

### Açıkça kapsam dışı (0.6 VE bu proposal onayından SONRAKİ ilk 0.7 turunda bile)

- Rebirth sistemi (kullanıcı: "açıkça gerekçelendirilip sonradan onaylanmadıkça EKLEMEYİN").
- Balance/sayısal değer finalizasyonu (bu belge YÖN önerir, KESİN sayı ÖNERMEZ).
- Referans görsellerden asset/ikon/renk/marka/pet/görsel-kimlik KOPYALAMA — yalnız yapısal ilham.
- Mevcut rotunda/Ember Grove'un silinmesi/üzerine yazılması.

---

## 4. Önerilen Dünya İlerleme Yapısı

**Koridor/yol modeli (tasarım, implementasyon DEĞİL):** mevcut `default` zone (rotunda + meydan)
ve `ember_grove`, yeni bir "İlerleme Yolu" (Progression Path) yapısının AÇILIŞ BÖLÜMÜ olarak
yeniden çerçevelenir — SİLİNMEZ, ÜZERİNE YAZILMAZ. Öneri: rotunda meydanı "Ana Kavşak" (Hub) rolü
üstlenir — oyuncu buradan mevcut Ember Grove portalına VE gelecekte eklenecek yeni zone
portallarına erişir. Fiziksel olarak, yeni zone'lar mevcut `ZoneBridge` tekniğinin (koridor +
eşik-geçişi) DEVAMI olarak, mevcut dünyanın DIŞINA (yeni X/Z koordinatlarında) inşa edilir —
mevcut geometri asla taşınmaz/yeniden boyutlandırılmaz.

**Zone dizisi önerisi (taslak, sayı/isim NİHAİ DEĞİL):**

| Sıra | Zone | Rol | Kilit koşulu (aday) | Luck/ödül çarpanı (yön, sayı DEĞİL) | Mutasyon havuzu ilişkisi |
|---|---|---|---|---|---|
| 1 | `default` (Ana Alan) | Giriş/hub, HER ZAMAN açık | Yok | Taban (1.0x, referans) | Kısıtlanmamış (mevcut davranış korunur) |
| 2 | `ember_grove` (Kor Korusu) | İlk tematik zone, HER ZAMAN erişilebilir kalır | Yok (mevcut davranış korunur — geriye dönük uyumluluk) | Hafif pozitif (mevcut 4-mutasyonluk kısıtlı havuz felsefesiyle tutarlı) | Kısıtlı (mevcut 4 mutasyon, DEĞİŞMEZ) |
| 3 | Yeni Zone A (isim TBD) | İlk "gerçek" ilerleme zonu | Koleksiyon-keşif eşiği VEYA Luck seviyesi eşiği (aşağıya bakınız) | Orta pozitif | Yeni, kısmen mevcut kataloğu genişleten bir alt-küme |
| 4 | Yeni Zone B | Orta ilerleme | Zone A'daki keşif/roll-sayısı eşiği + gunluk-gorev serisi | Daha yüksek pozitif | Yeni mutasyon ailesi |
| 5+ | Gelecek zone'lar | Uzun-vadeli ilerleme | Artan eşikler (Shards + Luck seviyesi + koleksiyon birleşimi) | Artan (KONTROLLÜ — bkz. aşağı) | Her biri kendi ailesi |

**Erken zone'ların değersizleşmesini önleme yöntemi:** `default` ve `ember_grove` ASLA
kilitlenmez/kapanmaz — bunlar her zaman erişilebilir "ana kavşak" ve "ilk tematik durak" olarak
kalır. Değersizleşmeyi önleyen somut mekanizmalar (tasarım önerisi, implementasyon değil):
- Her zone'un mutasyon havuzu KENDİNE ÖZGÜ kalır (mevcut `ZoneConfig.enabledMutationIds` deseni
  zaten bunu destekliyor) — geç-oyun oyuncusu bile erken koleksiyonu TAMAMLAMAK için erken
  zone'lara dönmek ZORUNDA kalır (Collection Index %100 hedefi erken zone'ları canlı tutar).
  Bu zaten mevcut `InspectService.collectionCount`/Collection Index mantığıyla DOĞAL olarak
  uyumludur — yeni bir "zorla ziyaret et" mekanizması İCAT EDİLMEZ.
  - Günlük görev sistemi (mevcut `DailyController`/`DailyPanelGui` ZATEN VAR) ileride
    zone-spesifik günlük hedefler alabilir (0.7+ önerisi, bu proposal'ın parçası değil, yalnız
    olasılık olarak not edilir).
- Sosyal/showcase değeri: erken zone'daki nadir bir mutasyon her zaman aynı nadir değeri taşır
  (rarity kodu zone-bağımsız, §2 Art Direction Bible kuralı) — "eski zone'un ödülleri değersiz"
  hissi YARATILMAZ çünkü nadir bir COMMON zone keşfi bile rarity rengiyle aynı sosyal ağırlığı
  taşır.

**Luck-modifier modeli (yön, sayı DEĞİL):** her zone'un luck çarpanı, RNGEngine'in ZATEN VAR OLAN
LuckMath önbellekli-tablo mekanizmasına (mevcut `RNGShared`/`RNGEngine`, MRNG-032'den beri) EK bir
zone-bazlı çarpan katmanı olarak eklenir — YENİ bir RNG motoru İCAT EDİLMEZ, mevcut formüle bir
zone-çarpanı terimi eklenir. **Bağlayıcı kısıt (kullanıcının kendi ilkesi, ADR-005 ile birebir
aynı):** gösterilen odds = gerçek odds — zone-bazlı çarpan UI'da (odds listesinde) her zaman
GÖRÜNÜR olmalı, gizli bir sunucu-içi çarpan OLAMAZ. Kontrolsüz luck enflasyonunu önleme: her
yeni zone çarpanı MEVCUT üst sınır mantığına (LuckMath'in zaten uyguladığı üst-sınır/diminishing-
returns deseni, MRNG-032) tabi olmalıdır — bu, kesin implementasyon aşamasında ayrı bir ekonomi
inceleme görevi gerektirir (bu proposal'ın kapsamı DIŞI, yalnız gereksinim olarak not edilir).

---

## 5. Önerilen Roll-Giriş UX Akışı

**Mevcut davranış (kod okundu, gerçek durum):** `MutationRollUI` (ScreenGui) `ResetOnSpawn=false`
ile oluşturulur ve Roll butonu dahil TÜM panel kalıcı olarak sol üstte görünür durumdadır — ayrı
bir "reveal overlay" YOKTUR, sonuç mevcut panel içindeki `resultLabel` metnini günceller. Roll
YALNIZ butona tıklanarak `RollRequest` remote'u üzerinden tetiklenir; fiziksel roll istasyonu
(MRNG-061 mimarisi) şu an HİÇBİR gameplay tetikleyicisine BAĞLI DEĞİL (yalnız görsel obje).

**Önerilen yeni akış (0.6 kapsamında değerlendirilebilir — AŞAĞIDAKİ NEDENLE):**

1. Oyuncu spawn olur, dünyayı (rotunda, roll istasyonu, podyumlar) GÖRÜR — HUD dünyayı
   KAPATMAYACAK şekilde ince/kenar-yerleşimli olur (bkz. §6).
2. Roll, İKİ eşdeğer yoldan KASITLI olarak tetiklenir:
   - Alt-orta Roll butonu (HUD).
   - Roll istasyonuyla etkileşim (YENİ: `ProximityPrompt` — mevcut roll istasyonu Part'ına
     eklenir, tetiklendiğinde AYNI mevcut `RollRequest` remote'unu ateşler — YENİ remote
     GEREKMEZ).
3. Reveal overlay (YENİ bir ayrı ScreenGui/Frame — mevcut `MutationRollUI` panelinden bağımsız)
   YALNIZ roll başlatıldığında görünür, mevcut `VFX_REVEAL_*`/`ANIM_ROLL_REVEAL` donmuş
   hook'larına bağlanır (yeni hook GEREKMEZ).
4. Reveal kapandığında oyuncu dünyaya TEMİZ döner — HUD normal (ince) durumuna geri döner.

**Neden bu 0.6 kapsamında değerlendirilebilir:** (a) `RollRequest` remote'u zaten var, yeniden
kullanılıyor — yeni networking davranışı YOK; (b) `ProximityPrompt` eklemek yalnız bir client-side
etkileşim tetikleyicisidir, sunucu tarafı MEVCUT `RollService`/`Validators` şemasını AYNEN
kullanır; (c) reveal overlay'in kendisi zaten donmuş `VFX_REVEAL_*`/`ANIM_ROLL_REVEAL` hook'larına
bağlanacak şekilde TASARLANMIŞTI (HOOK_CONTRACT.md, MRNG-053) — bu YENİ bir sözleşme değil,
VAR OLAN birinin ilk kez gerçek bir dinleyiciyle DOLDURULMASI. **Kesin karar kullanıcıya aittir**
— bu proposal yalnız "mümkün, mevcut sözleşmelerle" olduğunu teyit eder.

---

## 6. Önerilen HUD ve Panel Mimarisi

Kullanıcının yazılı spesifikasyonu esas alınmıştır (görsel referans bu oturumda mevcut değil).
Tüm elemanlar §2 Art Direction Bible'daki faceted/kesik-köşe dilini ve §7 UI hiyerarşi kuralını
(reveal > roll > envanter/equip/liderlik) takip eder.

### Sol taraf — birincil para birimleri/ilerleme kaynakları
- Shards (mevcut veri, `EconomyService`).
- Luck/RollSpeed/Storage seviyeleri (mevcut veri, `ProgressionService`) — kompakt ikon+sayı,
  DEBUG-tarzı etiket YOK (mevcut "Luck Lv.0 — 100 Shards" düz-metin tarzı yerine ikon+kısa
  sayı formatına geçiş — görsel, veri KAYNAĞI aynı).

### Sağ taraf — dikey hızlı-erişim butonları
- Shop (mevcut `MonetizationService`'e bağlanır — YENİ ekonomi mantığı gerekmez, mevcut ürün
  akışının sunumu).
- Index (mevcut Collection Index verisi, yeniden tasarlanmış panel — §Backpack/Index altında).
- Teleport (0.7 zone'ları geldiğinde anlamlı olur; 0.6'da tek hedef = mevcut iki zone arası hızlı
  geçiş, YENİ zone eklenmeden).
- Potions (0.6'da KİLİTLİ/"yakında" durumu — arka uç 0.7'ye kadar YOK).
- Upgrades (mevcut 3 track'in — Luck/RollSpeed/Storage — yeniden tasarlanmış sunumu; YENİ
  track'ler 0.7'de kilidi açılana kadar KİLİTLİ görünür).
- Rebirth: **EKLENMEZ** (kullanıcı talimatı — yalnız ayrıca gerekçelendirilip onaylanırsa).

### Alt orta — birincil döngü eylemleri
- Backpack/Envanter (mevcut `InventoryService` verisi).
- Roll (§5'teki yeni akış).
- Upgrade (hızlı erişim; tam panel sağ-taraf butonuyla da açılır).

### Üst orta — hafif bağlamsal bilgi
- Mevcut zone (mevcut `ZoneService.getPlayerZone`, client'a ZONE_ENTER/EXIT_TRANSITION hook'u
  henüz BAĞLI DEĞİL — bu bilginin HUD'da gösterilmesi, o bildirim mekanizmasının eklenmesini
  GEREKTİRİR; bu, HOOK_CONTRACT.md'nin kendi notunun işaret ettiği "ayrı teknik görev" tam
  burada devreye girer — 0.6 veya 0.7 kapsamına net şekilde atanmalı, bu proposal'da AÇIK karar
  olarak bırakılıyor).
- Aktif potion süresi (0.7'ye kadar boş/gizli — arka uç yok).
- Pity ilerlemesi (mevcut `PityConfig`/pity sayaç verisi — ZATEN VAR, yalnız sunumu taşınıyor).
- İzlenen hedef (mevcut günlük görev verisi, `DailyController`).
- Geçici roll durumu (roll sırasında kısa bir "rolling..." göstergesi — mevcut client-side state).

**Kalıcı dağınıklık önleme ilkesi:** üst-orta şerit yalnız AKTİF olan bilgiyi gösterir (pity
sayacı sıfırsa gizlenebilir, potion yoksa o slot boş kalır) — sürekli 5 öğe birden GÖRÜNMEZ.

### Büyük paneller (tasarım, implementasyon değil)
- **Backpack:** mevcut envanter verisi, kart-ızgara düzeni (mevcut liste yerine), rarity kenarlık
  rengi (§2 kanonik tablo), equip/salvage eylemleri KORUNUR (mevcut `onInventoryItemClick`/
  `onInventoryItemSalvage` callback'leri).
- **Collection Index:** mevcut `collectionDiscovered` verisi, ızgara düzeni, "???" gizleme
  KORUNUR (mevcut spoiler-önleme mantığı).
- **Upgrade:** mevcut 3 track + 0.7'de kilidi açılacak yeni track'ler için KİLİTLİ kart yer
  tutucuları (§7).
- **Potions:** 0.6'da TAMAMEN kilitli/"yakında" durumu (§8, arka uç yok).
- **Teleport:** 0.6'da iki mevcut zone arası; 0.7'de zone listesi büyür.

Tüm paneller mobil (dokunma ≥44px, Scale-tabanlı) ve konsol (mevcut `GamepadController`
odak-navigasyonu deseni) ile uyumlu tasarlanır — YENİ bir input sistemi İCAT EDİLMEZ, mevcut
`InputController`/`GamepadController` desenleri genişletilir.

---

## 6a. Kullanıcı Referans-UI Netleştirmesi (doğrudan kullanıcı açıklaması)

Önceki turda yüklenen referans görseller bu oturumda erişilebilir değildi (kullanıcı tarafça
görülüyordu, ancak modele iletilmedi). Kullanıcı bunu doğrulayıp §6'yı yazılı bir açıklamayla
netleştirdi. Bu bölüm o açıklamayı doğrudan kullanıcı talimatı olarak kayda geçirir; §6'nın
üstüne YENİ bir tasarım katmanı EKLEMEZ, yalnızca §6'daki elemanların YAPISAL karakterini
netleştirir.

**Yapısal olarak benimsenecek özellikler** (referans arayüzlerden, yalnızca strüktürel ilham):
- Sol tarafta büyük, kolay okunur sayaç grupları (§6 "Sol taraf" — mevcut Shards/Luck/RollSpeed/
  Storage verisiyle aynı, yalnız büyük/okunur biçimde).
- Sağda dikey hızlı-erişim menüsü (§6 "Sağ taraf" ile birebir örtüşüyor).
- Altta-ortada büyük, birincil-döngü butonları (§6 "Alt orta" ile birebir örtüşüyor).
- Kalın kontur/outline tipografi ve okunaklı ikonografi.
- Mobil-öncelikli dokunma hedefleri (§6'daki ≥44px kuralıyla tutarlı, ayrıca pekiştiriliyor).
- Panel arka planlarının dünyadan görsel olarak net ayrışması (kontrast/çerçeve/gölge).
- Büyük panel açıkken isteğe bağlı arka plan bulanıklaştırması (world blur) — yeni bir sistem
  değil, mevcut panel-açma akışına eklenecek bir görsel geçiş.
- Görsel envanter/index ızgaraları (§6 Backpack/Collection Index ızgara düzeniyle örtüşüyor).
- Genel "güçlü, ticari Roblox-simulator netliği" hissi — okunabilirlik ve anlık anlaşılırlık
  önceliği.

**Kopyalanmayacaklar (açık kullanıcı kısıtı):** referans arayüzlerin tam ikonları, evcil
hayvan/karakter varlıkları, renk paleti, marka/logo öğeleri, tipografi tedavisi (yazı tipi
ailesi/ağırlığı), buton şekilleri, piksel-piksel yerleşimler. Hiçbiri asset, kod veya doğrudan
görsel referans olarak içe aktarılmaz.

**Mutation RNG kimliğine çeviri zorunluluğu:** yukarıdaki yapısal özellikler yalnızca MRNG-060
Art Direction Bible'ın onaylı diliyle uygulanabilir — faceted/kesik-köşe (chamfered) çerçeveler,
kristal-kesim ikon kapları, kanonik rarity-renk vurguları (`RarityConfig`), Specimen Ring, Facet
Seam, Catalogue Mark, ölçülü müze/galeri-kabini sunumu (§18 müze/lab sınır tablosu). Herhangi bir
panel bu dilin dışına çıkarsa (örn. jenerik yuvarlak-köşe kart, marka-nötr ikon seti) §21
anti-generic kurallarını ihlal eder ve reddedilir.

**Kapsam notu:** bu netleştirme §6'yı DEĞİŞTİRMEZ, yalnız onun yorumunu bağlar. Hiçbir yeni
gameplay, remote, schema veya ekonomi öğesi eklemez; implementasyon bu belgenin onayından önce
başlamaz.

---

## 7. Upgrade Sistemi Tasarım Taslağı (implementasyon DEĞİL)

**Mevcut durum (önemli):** Luck/RollSpeed/Storage ZATEN VAR (`EconomyConfig.UPGRADES`,
`ProgressionService`, `costForLevel` formülü). 0.7 bu ÜÇÜNÜ yeniden İCAT ETMEZ — yalnız YENİ
track'ler ekler ve sunumu (§6) yeniler.

| Track | Amaç | Para birimi tipi | Max-seviye felsefesi | Mevcut ilerlemeyle etkileşim | Suistimal/denge riski | 0.7 mi sonrası mı |
|---|---|---|---|---|---|---|
| Luck (MEVCUT) | Rarity olasılık artışı | Shards | Zaten tanımlı (`EconomyConfig`) | Doğrudan RNGEngine luck-tablosu | Zaten kontrollü (LuckMath üst-sınırı) | Değişmiyor |
| RollSpeed (MEVCUT) | Roll bekleme süresini azaltır | Shards | Zaten tanımlı | Doğrudan roll cooldown | Zaten kontrollü | Değişmiyor |
| Storage (MEVCUT) | Envanter kapasitesi | Shards | Zaten tanımlı | Doğrudan `InventoryService` cap | Zaten kontrollü | Değişmiyor |
| Auto-roll eligibility | `FeatureFlags.AUTO_ROLL_ENABLED` yapısal olarak KAPALI iken bu track ANLAMSIZ — önce flag açılmalı (ayrı karar, bu proposal'ın kapsamı DIŞI) | Shards veya Luck-seviyesi eşiği | Açık/kapalı (binary) veya küçük kademe | `AutoRollService` (zaten iskelet var, MRNG-052) | YÜKSEK — pasif roll ekonomiyi hızlandırır, ayrı ekonomi incelemesi ZORUNLU | 0.7 (flag açma kararı AYRI, muhtemelen daha geç) |
| Shard gain | Roll başına Shard çarpanı | Shards (kendi kendini büyüten risk!) | Küçük, azalan getiri | `EconomyService` | ORTA-YÜKSEK — kendi para birimiyle kendini yükseltmek enflasyon riski taşır, dikkatli eğri gerekir | 0.7 |
| Potion duration | Potion etkisinin süresini uzatır | Shards | Orta | §8 Potion sistemine bağımlı | Potion sistemi olmadan ANLAMSIZ | 0.7 (Potion'dan SONRA) |
| Potion strength | Potion etkisinin gücünü artırır | Shards | Orta | §8 Potion sistemine bağımlı | Potion sistemi olmadan ANLAMSIZ | 0.7 (Potion'dan SONRA) |
| Zone progression support | Zone kilit eşiklerini hafifletir (örn. gereken keşif sayısını azaltır) | Shards VEYA koleksiyon-bazlı | Küçük, sınırlı | §4 zone kilit modeline bağımlı | ORTA — erken zone'ları anlamsızlaştırmamalı (§4'teki koruma ilkesiyle uyumlu tasarlanmalı) | 0.7 |

**Ortak tasarım kuralı:** her yeni track, MEVCUT `EconomyConfig.UPGRADES` desenini (baseCost,
growth, maxLevel alanları) TAKİP EDER — yeni bir veri şekli İCAT EDİLMEZ, yalnız yeni girişler
eklenir (schema-uyumlu ekleme, migration gerektirir ama YAPISAL DEĞİŞİKLİK değil — additive).

---

## 8. Potion Sistemi Tasarım Taslağı (implementasyon DEĞİL)

**Mevcut durum:** Potion sistemi ŞU AN HİÇ YOK — bu gerçekten yeni bir sistemdir, yukarıdaki
track'lerin aksine üzerine inşa edilecek bir temel yok.

**Kategoriler (taslak):** Luck Potion, Roll Speed Potion, Shard Gain Potion, Discovery Potion
(keşif/koleksiyon şansını artırır), zone-spesifik destek potion'u (YALNIZ net gerekçe varsa —
örn. belirli bir zone'un mutasyon havuzuna özel bir keşif artışı).

| Tasarım boyutu | Öneri | Gerekçe/kısıt |
|---|---|---|
| Edinim kaynağı | Shop (mevcut `MonetizationService`), günlük görev ödülü (mevcut `DailyController`), zone-bazlı nadir düşüş | Mevcut sistemlerle entegre, yeni bir "drop table" motoru icat edilmez |
| Envanter davranışı | Ayrı "Potions" envanter listesi (Backpack'ten bağımsız, `InventoryService`'in mutasyon-envanteri ile KARIŞTIRILMAZ) | Farklı veri tipi, farklı UI paneli (§6) |
| Aktivasyon akışı | Potions panelinden tıkla → sunucuya niyet gönder → sunucu doğrular+uygular | Server-authoritative, mevcut "client niyet gönderir, sunucu karar verir" ilkesiyle (CLAUDE.md D6) birebir tutarlı |
| Süre | Sabit süre (dakika), Potion Duration upgrade'i ile UZAR (§7) | Basit, öngörülebilir |
| Yığılma (stacking) politikası | ÖNERİ: aynı tip potion yığılmaz, yalnız SÜRE UZAR (basit, exploit-dirençli); farklı tipler AYNI ANDA aktif olabilir (örn. Luck + RollSpeed birlikte) | Karmaşık stack-matematiği riskini azaltır |
| Değiştirme/uzatma davranışı | Yeni aynı-tip potion kullanımı: kalan süreye YENİ süre EKLENİR (üst sınırla, sonsuz yığılmayı önlemek için) | Basit, sunucu tarafında tek bir `expiresAt` timestamp yeterli |
| Sunucu-yetkili zamanlayıcı davranışı | `expiresAt` sunucuda saklanır (profil verisi), client yalnız GÖRÜNTÜLER — süre hesaplaması İSTEMCİDE YAPILMAZ (D6 ilkesi) | Mevcut `DataService`/profil deseniyle tutarlı |
| Rejoin davranışı | `expiresAt` profilde kalıcı — oyuncu ayrılıp dönse bile süre GERÇEK ZAMANDA işlemeye devam eder (duraklamaz) | Basit, suistimal-dirençli (rejoin ile süre "dondurulamaz") |
| UI zamanlayıcı sunumu | Üst-orta HUD şeridinde (§6) kalan süre, yalnız AKTİF potion varken görünür | §6 dağınıklık-önleme ilkesiyle tutarlı |
| Upgrade etkileşimi | Potion Duration/Strength track'leri (§7) potion etkisini ÇARPAR — potion sistemi OLMADAN bu track'ler anlamsız, bu yüzden Potion sistemi ÖNCE gelir | Bağımlılık sırası: Potion sistemi → Potion upgrade track'leri |
| Zone bonusuyla etkileşim | Zone luck çarpanı (§4) ve Potion luck çarpanı AYNI ANDA aktifse ÇARPIMSAL DEĞİL, kontrollü bir formülle (üst sınırlı) birleşmeli — kesin formül ayrı bir ekonomi incelemesi gerektirir | Kontrolsüz luck enflasyonunu önleme ilkesi (§4, kullanıcının kendi kuralı) |
| Suistimal/anti-exploit | Sunucu-yetkili `expiresAt`, idempotent aktivasyon (ProcessReceipt idempotency deseniyle AYNI disiplin — CLAUDE.md güvenlik istisnası listesi), rate-limit potion aktivasyon remote'u | Mevcut MonetizationService receipt-idempotency deseninin AYNISI, yeniden icat edilmez |
| DataStore/schema etkileri | Profil şemasına YENİ alan(lar): `activePotions: {[potionId]: {expiresAt: number}}` benzeri bir yapı — bu bir SCHEMA MIGRATION gerektirir (mevcut v4→v5 gibi), CLAUDE.md güvenlik istisnası kapsamında (migration + fixture testi ZORUNLU) | 0.7'nin en riskli tekil parçası — ayrı, dikkatli bir görev olarak ele alınmalı |

**Bu bölümde HİÇBİR kod, remote, schema alanı veya ekonomi değeri YAZILMADI/EKLENMEDİ** — yalnız
tasarım.

---

## 9. Revize Edilmiş İmplementasyon Yol Haritası (yalnız TASLAK sıra, kesin görev numaraları
## kullanıcı onayından SONRA MRNG-0XX olarak atanır)

### Faz A — 0.6 tamamlama (mevcut sıra + HUD/roll-akışı genişletmesi)
1. Ember Grove karanlık-alan + PP-farkı küçük düzeltme turu (mevcut r3 üzerine, YENİ geometri/zone
   YOK) — risk: DÜŞÜK.
2. MRNG-063/064 (Mutation Asset Pass, Character Readability) — orijinal sıra.
3. MRNG-065 (UI Art Pass) — GENİŞLETİLMİŞ kapsam: §6 HUD mimarisi + Backpack/Index yeniden
   tasarımı + Upgrade/Potion kilitli-durum yer tutucuları.
4. Roll-giriş UX değişikliği (§5) — YENİ `ProximityPrompt` (client-side) + reveal overlay
   (mevcut hook'lara bağlı) — risk: DÜŞÜK-ORTA (yeni client-side tetikleyici, sunucu şeması
   değişmiyor).
5. MRNG-066 (UX Polish), 067 (Mobile/Console) — orijinal sıra, HUD'a uyarlanmış.
6. MRNG-068-074 (Animation/VFX/Audio/Camera/Accessibility/Screenshot/Final Perf) — orijinal sıra.
7. **Onay kapısı:** 0.6 final kapanış QA (mevcut plan, değişmedi).

### Faz B — 0.7 tasarım detaylandırma (implementasyon HENÜZ değil)
1. Zone A/B tam tasarım dokümanı (isim, tema, kesin kilit eşiği ADAYLARI, mutasyon ailesi taslağı).
2. Ekonomi inceleme görevi: zone-luck-çarpanı + potion-luck-çarpanı birleşim formülü, upgrade
   track maliyetleri (kesin sayılar burada belirlenir, bu proposal'da DEĞİL).
3. Şema migration tasarımı (v4→v5: potions + yeni upgrade alanları + zone-ilerleme alanları) +
   fixture test planı.
4. **Onay kapısı:** kullanıcı Faz B çıktısını (kesin sayılar dahil) onaylar.

### Faz C — 0.7 implementasyon (yalnız Faz B onayından SONRA)
1. Şema migration (v4→v5) + fixture testleri — güvenlik istisnası disiplini (CLAUDE.md).
2. Yeni zone geometrisi (world-builder, mevcut rotunda/Ember Grove'a DOKUNMADAN, yalnız EKLEME).
3. Zone kilit mantığı (yeni Server servisi + Validators şeması + fuzz test — yeni remote gerekiyorsa
   threat-model satırı ZORUNLU).
4. Upgrade sistemi genişletmesi (yeni track'ler, mevcut desene ek).
5. Potion sistemi (yeni servis + schema + remote + UI + idempotency/rejoin testleri).
6. **Onay kapısı:** her alt-adımdan sonra checkpoint + kullanıcı incelemesi (0.6'daki disiplinin
   AYNISI).

**Bağımlılıklar:** Potion sistemi → Potion upgrade track'leri (§7 notu). Zone kilit mantığı →
zone-luck-çarpanı ekonomi incelemesi. HUD mimarisi (Faz A) → tüm 0.7 panelleri (Faz C) AYNI temel
üzerine inşa edilir, yeniden yapılmaz.

---

## 10. Risk Analizi

| Risk kategorisi | Değerlendirme | Azaltma |
|---|---|---|
| DataStore/şema riski | ORTA-YÜKSEK — Potion sistemi + yeni upgrade alanları gerçek bir v4→v5 migration gerektirir | CLAUDE.md güvenlik istisnası disiplini AYNEN uygulanır: migration + fixture testi, kısayol YOK (bu oturumda MRNG-050/051'de zaten kanıtlanmış disiplin) |
| Ekonomi enflasyonu | YÜKSEK — zone-çarpanı + potion-çarpanı + yeni upgrade track'leri (özellikle Shard Gain'in kendi kendini büyütme riski) BİRLEŞTİĞİNDE kontrolsüz büyüme riski taşır | Ayrı, ÖZEL bir ekonomi inceleme görevi (Faz B, madde 2) ZORUNLU kılınır; mevcut LuckMath üst-sınır deseni referans alınır; gösterilen-odds=gerçek-odds ilkesi HER yeni çarpan için sınanır |
| UI dağınıklığı | ORTA — 5 sağ-buton + 3 alt-buton + üst-orta bağlamsal şerit, dikkatli hiyerarşi olmadan "generic pet sim" hissi yaratabilir | §2 Art Direction Bible disiplini + §6 "yalnız aktif bilgi görünür" ilkesi + art-director incelemesi (MRNG-060 sözleşmesi zaten bunu zorunlu kılıyor) |
| Mobil performans | DÜŞÜK-ORTA — yeni zone'lar + yeni paneller performans bütçesini genişletir | Mevcut `05_PERFORMANCE_BUDGET.md` disiplini + her yeni zone için ayrı bütçe ölçümü (mevcut yöntemle) |
| Kapsam genişlemesi | YÜKSEK (bu proposal'ın kendisi bunun kanıtı) | Bu belgenin TÜM amacı bu riski kontrol etmek — 0.6/0.7 sınırı KESİN çizildi (§3), her yeni fikir bu sınıra göre test edilir |
| Rollback başarısızlığı | DÜŞÜK — bu oturumda hash-doğrulanmış checkpoint disiplini 3 kez başarıyla kanıtlandı | §2'deki AYNI disiplin 0.7 boyunca sürdürülür, her büyük adımdan sonra tekrarlanır |
| Donmuş sözleşmelerin geçersiz kılınması | DÜŞÜK — bu proposal hiçbir mevcut hook ID'sini KALDIRMIYOR/yeniden ADLANDIRMIYOR, yalnız YENİ additive ID'ler öneriyor (örn. ZONE_ENTER/EXIT_TRANSITION'ın gerçek bağlanması) | HOOK_CONTRACT.md versiyonlama kuralı (additive = CONTRACT_VERSION artmaz) AYNEN uygulanır; yapısal değişiklik gerekiyorsa ADR + versiyon artışı ZORUNLU |

---

## Sonraki Adım

Bu belge TASLAKTIR. CLAUDE.md ve bu oturumun talimatı gereği: **hiçbir implementasyon (0.6 devamı
dahil MRNG-063+) bu proposal'ın kullanıcı tarafından açıkça onaylanmasından ÖNCE BAŞLAMAZ.**
Onay, aşağıdakilerin AYRI AYRI teyidini gerektirir:
1. §3'teki 0.6/0.7 sınırının kabulü (veya düzeltme talebi),
2. §5'teki roll-giriş UX değişikliğinin 0.6 kapsamına alınıp alınmayacağı,
3. §9 Faz A'nın MRNG numaralandırmasıyla resmileştirilmesi için onay,
4. §4/§7/§8'deki tasarım yönlerinin genel kabulü (kesin sayılar HENÜZ istenmiyor, yalnız yön).

Onay sonrası: bu proposal branch'i (`proposal/0.7-progression-expansion`) `main`'e merge
EDİLMEDEN önce, hangi bölümlerin `docs/planning/` altında KALICI hale geleceği (örn.
`07_IMPLEMENTATION_BACKLOG.md`'ye yeni epic/task girişleri) ayrıca kullanıcıyla netleştirilir.
