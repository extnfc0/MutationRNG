# 22. 0.7 Corridor World and Zone Sequence Specification (MRNG-076)

Statü: PLANLAMA. Bu belge yalnız TASARIM üretir — gerçek geometri/ışık üretimi (world-builder/
lighting-director çağrısı) MRNG-083'e kadar YAPILMAZ. `Place1.rbxl` bu belgeyle DEĞİŞMEDİ.

Kaynak: `ZoneConfig.luau` (mevcut 2 zone: `default`, `ember_grove`), `ZoneService.luau`
(XZ-kutu tespiti, `EMBER_GROVE_CENTER=(150,0.5,0)`, `EMBER_GROVE_SIZE=(40,1,40)`),
`docs/state/CURRENT_STATE.json` (MRNG-061/062 dünya notları: rotunda X-ekseninde, portal/eşik
X=130'da, ZoneBridge 85-stud boşluğu köprülüyor, EmberGrove merkezi X=150).

## 1. Ana Kavşak'ın rolü (DEĞİŞMEZ — kullanıcı kararı)

Ana Kavşak (mevcut `default` zone, rotunda) **kalıcı başlangıç merkezidir** — her zaman
erişilebilir, hiçbir unlock koşulu yok, oyuncunun spawn noktası ve roll istasyonu burada kalır.
Genişleyen koridor dünyası bu merkezden DIŞA doğru büyür; rotunda asla "eski/terk edilmiş" bir
alana dönüşmez — MRNG-081/087'nin UI wiring'i rotundadaki roll istasyonunu her zaman birincil
etkileşim noktası olarak tutar.

## 2. Zone sırası (0.7 kapsamı: yalnız Ember Grove finalize; sonrakiler yer tutucu)

```
Ana Kavşak (default, KALICI-AÇIK)
   │  [Portal/eşik, mevcut X≈130 sınırı — ZoneBridge devamı]
   ▼
Ember Grove (ember_grove, İLK KİLİTLENEBİLİR zone — 0.7'de finalize)
   │  [gelecek eşik — 0.7'de yalnız YER TUTUCU, geometri YOK]
   ▼
Future Zone B (0.7'de İSİMSİZ/TEMASIZ yer tutucu — 0.8+'a bırakılır)
   │
   ▼
Future Zone C+ (0.8+ yer tutucu, İCAT EDİLMEDİ)
```

**Bağlayıcı kısıt (kullanıcı kararı):** sıra **doğrusal/koridor** — dallanan bir zone ağacı YOK.
Her zone tek bir önceki ve (varsa) tek bir sonraki zone'a bağlanır. Bu, `ZoneService`'in mevcut
tek-önceki-zone tespit modeliyle (XZ-kutu, birbirini dışlayan bölgeler) doğrudan uyumludur —
çoklu-yön dallanma yeni bir tespit mimarisi gerektirirdi (0.7 kapsamı dışı).

## 3. Ember Grove unlock akışı (finalize — MRNG-081'in uygulayacağı)

- **Eşik bileşeni: TEK bileşen — roll sayısı** (kullanıcı kısıtı: "ilk unlock aşırı bileşik
  olmayan bir kapı olmalı"). Kesin sayı MRNG-077'nin ekonomi simülasyonundan: **100 roll**
  (bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md` §13 — cooldown-bound teorik minimum ~3.3 dakika,
  gerçekçi oynanışta hareket/UI/roll-dışı zaman dahil ~5-10 dakika, "düşük sürtünme" hedefine
  uygun).
- **Kalıcılık:** `unlockedZones.ember_grove = true` bir kez yazıldıktan sonra ASLA `false`'a
  dönmez (MRNG-081 kabul kriteri, şema spec §2).
- **Sunum:** eşiğe ulaşınca `ZONE_ENTER_TRANSITION`'a benzer bir tek-seferlik "unlock" bildirimi
  (yeni hook İCAT EDİLMEDEN — mevcut `ZONE_ENTER_TRANSITION`/`ZONE_EXIT_TRANSITION` rezerve
  ID'leri MRNG-079 §5'te zaten bu amaç için işaretli) + HUD'da kilitli-ikondan açık-ikona geçiş
  (mevcut kilitli-buton görsel dili, MRNG-072 kontrast disiplinini takip eder).
- **Fiziksel giriş kısıtlaması:** kilitliyken Ember Grove'a fiziksel giriş ya (a) görünmez bir
  duvar/ışık-bariyeriyle ENGELLENİR ya da (b) girilse bile `ZoneService.getPlayerZone` zone'u
  doğru rapor etse dahi `RNGEngine.roll`'un zone-luck teriminin uygulanması `unlockedZones`
  kontrolüne BAĞLI kılınır (server-authoritative "girilse bile fayda YOK" — MRNG-081/082
  kesişimi). **Önerilen: (b)** — (a) fiziksel bariyer world-builder işi gerektirir ve oyuncuyu
  dünyayı keşfetmekten mahrum bırakır; (b) zaten server-authoritative doğrulamayla tutarlı ve
  ek geometri gerektirmez.

## 4. Portal/geçiş noktası yerleşimi

Mevcut `ZoneBridge` (MRNG-061/062 r2'de kurulan 19 parçalık köprü, X≈130 eşiğinde, 85-stud
Ana-Kavşak↔Ember-Grove boşluğunu kapatan) **AYNEN KORUNUR** — yeniden inşa edilmez. Bu, gelecek
zone'lar için de şablon: her yeni zone geçişi kendi `ZoneBridge`-benzeri koridor segmentiyle
bağlanır (isimlendirme deseni: `Workspace.Map.<ZoneId>Bridge`), rotunda/Ember Grove'a dokunmadan
yalnız EKLEME (proposal §1 "NE DOKUNULMADAN KALIYOR" ilkesi).

- **Eşik/kilit göstergesi konumu:** mevcut X≈130 hattında (zaten fiziksel eşik ve
  `ZoneService.isWithinEmberGrove` sınırıyla ÇAKIŞAN nokta) bir kilit-durumu göstergesi (ör.
  ProximityPrompt benzeri bir "Locked" işareti veya statik tabela) — gerçek görsel üretim
  MRNG-083'te, burada yalnız KONUM kararı.
- **Gelecek zone eşiği:** Ember Grove'un uzak ucunda (mevcut geometri sınırının ötesinde) yer
  tutucu bir "devam yolu" konumu ayrılır — 0.7'de geometri YOK, yalnız gelecek MRNG-083+'ün
  nereye inşa edeceğine dair bir koordinat notu (MRNG-083 sırasında world-builder tarafından
  kesinleştirilir).

## 5. Hareket mesafeleri, backtracking, teleport

- **Mesafe:** Ana Kavşak → Ember Grove mevcut 85-stud köprü mesafesi KORUNUR (zaten MRNG-061/062
  r2'de inşa edildi, yeniden ölçülmez). Gelecek zone'lar için hedef: benzer büyüklükte (60-100
  stud) segmentler — çok kısa (anlamsız geçiş hissi) veya çok uzun (gereksiz yürüme sürtünmesi)
  olmaktan kaçınılır.
- **Backtracking:** oyuncu fiziksel olarak GERİ yürüyerek önceki zone'lara her zaman
  dönebilir — koridor tek-yönlü bir "point of no return" İÇERMEZ (proposal'ın "önceki zone'lar
  koleksiyon değerini korur" ilkesiyle tutarlı, geri dönüşü engellemek bu değeri anlamsızlaştırır).
- **Teleport:** `TeleportToZoneRequest` (MRNG-079 §2) yalnız `unlockedZones`'ta işaretli
  zone'lara izin verir — bu, fiziksel yürüyüşün YERİNE geçen bir hızlı-seyahat kolaylığıdır,
  fiziksel bağlantıyı GEÇERSİZ KILMAZ (koridor hâlâ yürünebilir kalır, teleport yalnız UX
  kolaylığı).

## 6. Unlock sunumu (UI + dünya)

- HUD'daki Teleport/zone-seçici girişi kilitliyken kilitli-ikon (MRNG-072 kontrast deseni), açık
  olduğunda gerçek zone adı + küçük önizleme rengi (RarityConfig renk paletiyle KARIŞTIRILMAZ —
  zone kimliği kendi renk diline sahip, Art Direction Bible §17 default zone kimliği + Ember
  Grove'un kendi sıcak-kor paleti).
- Unlock ANI: kısa bir tek-seferlik bildirim (toast benzeri, MRNG-066 kilitli-özellik mesajlaşma
  desenine PARALEL ama "artık açıldı" yönünde) — sürükleyici bir cutscene İCAT EDİLMEZ (0.7
  kapsamı dışı, gereksiz karmaşıklık).

## 7. Mevcut zone'ların değeri (rotunda + Ember Grove'un "eskimemesi")

Proposal §"Earlier zones retain exclusive mutation pools" kararı: `ZoneConfig.ember_grove.
enabledMutationIds` (4 mutasyon, MUT_EMBER_AURA/MAGMA_FISTS/CRYSTAL_SKULL/GILDED_VEINS) DEĞİŞMEZ
— bu mutasyonlar yalnız Ember Grove'da çıkar, oyuncu koleksiyonunu tamamlamak için zone'a
DÖNMEK ZORUNDA kalır (backtracking §5 ile tutarlı). Gelecek zone'lar AYNI deseni takip eder: her
yeni zone kendi `enabledMutationIds` alt-kümesini alır, `default` zone HER ZAMAN tam katalogdur
(mevcut davranış, DEĞİŞMEZ).

## 8. Pure-geometry vs. gameplay-service sorumlulukları

| Sorumluluk | Katman | Gerekçe |
|---|---|---|
| Zone tespiti (XZ-kutu) | `ZoneService.luau` (server) | Mevcut desen, D6 server-authority — DEĞİŞMEZ |
| Zone kilit durumu (`unlockedZones`) | Yeni `ZoneProgressionService.luau` (MRNG-081) | Persistans + yetki kararı, `ZoneService`'in fiziksel tespitinden AYRI katman |
| Zone-luck bonus hesaplama | `LuckMath`/`EffectiveLuckMath` (shared) | MRNG-082, RNGEngine+RNGShared'ın AYNI kaynağı |
| Fiziksel geometri (Part/portal/köprü) | Studio dünyası (world-builder, MRNG-083) | ADR-009 görsel agent kilidi — üretim yalnız MRNG-083'te |
| Işık/atmosfer | Studio dünyası (lighting-director, MRNG-083) | Aynı kilit |
| Unlock UI sunumu | `UIController.luau`/yeni `ZoneController.luau` | MRNG-087, D2 ayrımı (veri Shared, render Client) |

**Bu görevin ürettiği tek somut çıktı bu belgedir — hiçbir Part/script/remote bu oturumda
oluşturulmadı.**

## 9. Kabul kriteri (MRNG-076'nın kapanışı için)

- [x] Zone sırası (doğrusal koridor) belirlendi.
- [x] Ember Grove unlock akışı (eşik bileşeni, kalıcılık, sunum, fiziksel kısıt) finalize edildi.
- [x] Portal/köprü yerleşimi (mevcut ZoneBridge korunuyor) doğrulandı.
- [x] Hareket mesafesi/backtracking/teleport davranışı tanımlandı.
- [x] Pure-geometry vs. gameplay-service sorumluluk tablosu net.
- [ ] Kullanıcı bu belgeyi + art-director/world-builder feasibility yorumunu (salt-okunur,
      ÜRETİM YOK) onaylar.
