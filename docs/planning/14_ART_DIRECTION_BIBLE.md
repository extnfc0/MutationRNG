# 14. Art Direction Bible (MRNG-060)

Statü: **ONAYLANDI ve DONDURULDU (2026-07-21) — 0.6'nın bağlayıcı görsel otoritesi.** Taslak
değildir. Kullanıcı v2'yi (kuzey yıldızı + imza şekil dili + motifler + genişletilmiş default
zone + müze/laboratuvar sınırı + referans panosu + sahne mockup'ları + güçlendirilmiş
anti-generic kurallar) açıkça onayladı. Onayla birlikte gelen tek bağlayıcı netleştirme
§16'nın sonuna eklendi (rarity halesi/Specimen Ring'in sürekli-açık DEĞİL, sunum-anı aracı
olduğu netliği) — bu, aşağıdaki içeriğin geri kalanını DEĞİŞTİRMEZ, yalnız §16'yı netleştirir.
Uygulama sırası ve kapıları: `docs/planning/15_0_6_EXECUTION_ORDER.md`.

Bu belge yalnız üretim spesifikasyonudur;
canlı oyun implementasyonuna (kod, Studio içeriği) DOKUNMAZ. 0.6 başladığında `art-director`,
`world-builder`, `lighting-director`, `ui-designer`, `vfx-designer`, `sound-designer`,
`showcase-photographer` bu belgeyi bağlayıcı üretim sözleşmesi olarak kullanır.

Ön koşullar tamamlandı: 0.5x Place1.rbxl sync/deployment gate PASS (`docs/handoffs/0.5x_PLACE_SYNC_VERIFICATION.md`),
görsel-üretim agent adaptasyonları PASS (MRNG-090/091/092/094, `docs/state/CURRENT_STATE.json`).

Bu belge, mevcut kod tabanındaki gerçek veriye dayanır — icat edilmiş placeholder değil:
`RarityConfig.luau` (5 katman, kanonik renkler), `ZoneConfig.luau` (zone isimleri/temaları),
`MutationCatalog.luau` (slot tipleri), `HOOK_CONTRACT.md` (donmuş sunum kancaları, CONTRACT_VERSION=1).

**REVİZYON v2 (2026-07-21):** Kullanıcı, ilk taslağın ("sıcak galeri + davetkâr macera parkı")
ayırt edici bir imza dil için fazla genel olduğunu belirtti — 0.6 üretimine başlamadan önce
somut bir imza tasarım dili tanımlanmalı. Bu revizyon §1-14'ü DEĞİŞTİRMEDEN korur (tüm çapraz
referanslar, rarity renk kodu, donmuş hook sözleşmesi, performans/mobil/konsol/0.6-sınırı
kuralları aynen geçerli) ve şu yeni bölümleri EKLER: Vizyon/Kuzey Yıldızı (bu bölümün hemen
altında), §15 İmza Şekil Dili, §16 Tekrarlayan İmza Motifleri, §17 Default Zone Kimliği
(genişletilmiş), §18 Müze/Galeri vs Laboratuvar Sınırı, §19 Görsel Referans Panosu, §20 Sahne
Mockup Spesifikasyonları, §21 Genişletilmiş Anti-Generic Kurallar. Hiçbir yeni gameplay, zone,
lore sistemi, para birimi, hook veya schema eklenmedi — yalnız var olan sistemlerin görsel
üretim spesifikasyonu derinleştirildi.

---

## VİZYON / KUZEY YILDIZI

**Kuzey yıldızı cümlesi (her üretim kararının test edileceği tek ölçü):**

> **Mutation RNG, tek bir ekran görüntüsünden tanınmalı: her mutasyonun kendi rarity renginde
> kesik-yüzeyli (faceted) bir ışık halesi içinde sergilendiği, dev ölçekte inşa edilmiş bir
> kristal-kesim numune galerisi — dünya, keşif anının etrafına kurulmuş devasa bir mücevher
> kabini gibi okunmalı.**

Bu cümle "sıcak galeri" tanımından KASITLI olarak daha somuttur: belirli bir GEOMETRİK/MATERYAL
imza (kesik-yüzey/faceted kesim) ve belirli bir TEKRARLAYAN GÖRSEL MOTIF (rarity-renkli ışık
halesi) verir — aşağıdaki §15-16 bu cümleyi doğrudan üretilebilir kurallara çevirir. Herhangi bir
0.6 üretim kararı bu cümleyle test edilir: "bu, kesik-yüzey/kristal-kesim dilini mi kullanıyor,
rarity halesini mi taşıyor? Değilse, jenerik bir Roblox ortamına kayıyoruz demektir."

---

## 1. Ana Görsel Tema ve Dünya Fantezisi

Mutation RNG bir **koleksiyon/RNG/ilerleme/sosyal-gösteriş** oyunudur (CLAUDE.md proje kimliği) —
korku, kule savunma veya kaçış odası DEĞİLDİR. Görsel dünya bu gerçeği hizmet eder:

**Fantezi çekirdeği:** oyuncu bir "mutasyon avcısı/koleksiyoncusu"dur; dünyanın farklı bölgeleri
(zone'lar) farklı mutasyon aileleri barındıran yarı-doğal, yarı-fantastik ortamlardır. Zone'lar
gerçekçi biyomlar değil, **her biri kendi mutasyon ailesinin görsel ekosistemidir** — örn. mevcut
`ember_grove` ("Kor Korusu") ateş/magma/kristal temalı mutasyonları (Ember Aura, Magma Fists,
Crystal Skull, Gilded Veins) barındırıyor; zonun görsel kimliği (sıcak turuncu-kırmızı ışık, kor
parçacıkları, obsidyen/kristal materyal dili) bu mutasyon ailesinin doğal yaşam alanı hissini
vermeli. Yeni zone'lar eklendikçe her biri kendi mutasyon ailesinin "doğal yaşam alanı" mantığıyla
tasarlanır — zone teması, o zonda çıkan mutasyonların görsel diline önceden ipucu verir.

**Merkezi duygu:** RNG anının kendisi — "roll" — oyunun duygusal çekirdeğidir. Her şey (ışık,
kamera, ses, UI sükuneti) bu anın etrafında inşa edilir. Dünya güzel ama sakin; roll anı ve
mutasyonun kendisi her zaman en yüksek görsel önceliğe sahiptir. Bu, `art-director`,
`lighting-director`, `vfx-designer`, `ui-designer` promptlarına zaten eklenmiş "reveal moment is
the focal point" kuralının kaynağıdır.

**Ton:** parlak, davetkâr, koleksiyona-övgü (tycoon'un "ödül hissi" ile adventure'ın "keşif
merakı" arası) — korku/kasvet YOK, aşırı çocuksu/karikatür de YOK. Materyal ve ışık gerçekçilikten
ziyade "vitrindeki değerli obje" hissini hedefler (bkz. §3 Materyal Dili).

---

## 2. Renk Paleti ve Kontrast Kuralları

**Rarity renk kodu KANONİKTİR — icat edilmez, `RarityConfig.luau`'dan alınır (tüm 0.6 agent'ları
bu tabloyu birebir kullanmalı):**

| Rarity | RGB | Hex (yaklaşık) | Görsel ağırlık |
|---|---|---|---|
| Common | 178,178,178 | #B2B2B2 | minimal, neredeyse sessiz |
| Uncommon | 88,195,106 | #58C36A | hafif canlı, sakin yeşil |
| Rare | 66,133,244 | #4285F4 | doygun, net mavi |
| Epic | 170,82,222 | #AA52DE | dramatik mor, `announceGlobal=true` |
| Legendary | 240,165,0 | #F0A500 | altın/turuncu, `announceGlobal=true`, en yüksek VFX/ışık/ses yoğunluğu |

**Kural — bu renk kodu ASLA yeniden tanımlanmaz.** Yeni bir rarity rengi gerekiyormuş gibi
hissettiren her durumda önce `RarityConfig.luau`'ya bakılır; kod ile görsel belge arasında
uyuşmazlık varsa kod kazanır (CLAUDE.md "gösterilen odds = gerçek odds" ilkesiyle aynı disiplin:
gösterilen renk = gerçek rarity verisi).

**Genel sahne paleti (zone/UI/ortam, rarity DIŞI):** nötr, ılık-nötr taban (bkz. `ui-designer`
ve `lighting-director` promptlarına eklenen RNG/Collection bölümleri) — sahne kendi başına
doygun olmamalı, aksi halde rarity renk kodu zeminde kaybolur. 70/30 kuralı (bir sıcaklık baskın,
diğeri kontrollü aksan) tüm zone paletlerinde geçerli.

**Kontrast disiplini:** her zone paleti, üstüne yerleştirilecek mutasyonun (herhangi bir rarity
renginde) kaybolmayacağı kadar kontrast ayırmalıdır. Test: zone rengi + rarity rengi yan yana
konduğunda ayırt edilebilir olmalı — özellikle Common (gri) ve Uncommon (yeşil) düşük-doygunluk
zonlarda kaybolma riski taşır, bu yüzden zone tabanı asla gri/yeşil-baskın olmamalı.

---

## 3. Materyal Dili

Roblox materyal paleti "vitrindeki değerli obje" hissini hedefler, ham gerçekçilik değil:

- **Common/Uncommon mutasyonlar:** SmoothPlastic, Fabric, Wood — mütevazı, mat materyaller.
- **Rare:** Glass, Metal, ProfileCloth (varsa) — netlik ve zanaat hissi artar.
- **Epic/Legendary:** Neon (yalnız ince aksan parçalarında — `vfx-designer`/`world-builder`
  promptlarındaki "no large Neon surfaces" kısıtı burada da geçerli), ForceField (enerji/aura
  efektleri için), reflektif Metal/Glass — ışığı aktif olarak yakalayan/yayan materyaller.
- **Zone ortam materyali:** zonun mutasyon ailesiyle uyumlu (örn. `ember_grove`: CorrodedMetal,
  Basalt/Slate, Neon-ince-damar obsidyen çatlakları) ama HER ZAMAN rarity materyalinden daha
  düşük parlaklık/doygunlukta — zemin asla mutasyonla materyal-yoğunluğu yarışına girmez.

**Yasak:** foto-gerçekçi PBR benzeri doku hedefleme (Roblox bunu native desteklemiyor, çabaya
değmez); rarity'den bağımsız rastgele Neon kullanımı (Neon SADECE rarity/enerji anlamı taşıdığında
kullanılır, dekoratif parıltı için değil).

---

## 4. Rarity-Spesifik Işık / VFX / Ses Kodu

Bu bölüm `docs/contracts/HOOK_CONTRACT.md`'nin donmuş kancalarına doğrudan bağlanır — icat
edilmiş bir tetikleme mekanizması DEĞİL, var olan `VFX_REVEAL_*` / `AUDIO_*` / `ANIM_*` /
`CAMERA_RARITY_FOCUS` kancalarının üretim karşılığıdır.

| Rarity | Işık | VFX yoğunluğu | Ses | Kamera |
|---|---|---|---|---|
| Common | Değişmez / yok | Minimal, belki hiç parçacık | Kısa/hafif ping veya sessiz | Yok |
| Uncommon | Hafif renk-vurgusu (rarity rengi, kısa) | Küçük parçacık patlaması | Kısa, hafif tatmin edici | Yok |
| Rare | Belirgin ışık nabzı | Orta parçacık + kısa ışın/beam | Net, doygun sting | Yok |
| Epic | Güçlü ışık nabzı + kısa bloom artışı | Büyük patlama, çoklu katman | Dramatik sting | `CAMERA_RARITY_FOCUS` — global anons |
| Legendary | Oyunun en dramatik ışık anı (kısa exposure/bloom beat) | Oyunun en büyük efekti | Oyunun en anımsatıcı ses anı | `CAMERA_RARITY_FOCUS` — global anons |

**Kademe farkı BÜYÜK ve BARİZ olmalı** — oyuncu rarity etiketini okumadan, salt ışık/ses/VFX
yoğunluğundan hangi kademede olduğunu hissetmeli (bkz. `art-director` promptuna eklenen
"rarity must be instantly legible" kuralı).

**Ambient (zone) katmanı HER ZAMAN reveal anının altında kalır** — hiçbir zone ambiyansı
(ışık, ses, VFX) reveal anıyla görsel/işitsel rekabete girmeyecek şekilde tasarlanır
(`lighting-director`/`sound-designer`/`vfx-designer` promptlarındaki "ambient stays subordinate"
kuralı).

---

## 5. Zone'ları Görsel Olarak Ayırt Etme Kuralları

- Her zone, o zonda çıkan mutasyon ailesinin materyal/renk diliyle **önceden ipucu** verir
  (bkz. §1 — `ember_grove` örneği).
- Zone-arası fark **materyal + ortam ışığı + ambient VFX/ses** ile kurulur, rarity renk koduyla
  ASLA (rarity kodu zone'dan bağımsız evrensel kalmalı — bir zone kendi "rarity rengi" icat
  edemez, bu §2'deki kanonik tabloyu bozar).
- `default` zone ("Ana Alan") kısıtlanmamış havuzu temsil ettiği için görsel olarak NÖTR/genel
  referans zonu olmalı — diğer tüm zone'ların karşılaştırma noktası.
- Yeni zone eklendiğinde ilk adım her zaman: o zonun `enabledMutationIds` listesindeki
  mutasyonların ortak görsel/tematik ipucunu (`MutationCatalog.luau`'dan `displayName`/slot)
  okumak, sonra zone paletini o temaya göre tasarlamak — asıl kod değişmeden, yalnız spec/prompt
  aşamasında.

---

## 6. Karakter ve Mutasyon Okunabilirlik Kuralları

- Slot tipleri kanoniktir (`MutationCatalog.luau`): `Head`, `Torso`, `Arms`, `Legs`, `Aura`,
  `FullForm`. Her slot tipinin kendi okunabilirlik hedefi vardır:
  - `Head`/`Torso`/`Arms`/`Legs`: karakter silüetini bozmadan net görünmeli — küçük ölçekte
    (envanter ikonu, uzak mesafe) bile tanınabilir olmalı.
  - `Aura`: karakteri saran/çevreleyen efekt — asla karakterin kendisini veya diğer oyuncuların
    görüş alanını tıkamamalı (kalabalık alanlarda performans+okunabilirlik ikilemi, bkz. §8).
  - `FullForm`: en dramatik slot (tam vücut dönüşümü) — yalnız Epic/Legendary'de kullanılan
    örnekler var (Obsidian Colossus, Prismatic Wraith) — bu slotun rarity ile doğal örtüşmesi
    korunmalı: düşük rarity'de `FullForm` kullanılırsa bile görsel yoğunluk düşük kalmalı.
- **Ekipli mutasyon her zaman zone/UI arka planına karşı kontrastlı kalmalı** (bkz. §2 kontrast
  kuralı) — bu, "sosyal flex" anının (CLAUDE.md proje kimliği) çalışması için zorunlu.
- Rarity rengi, mutasyonun kendi materyalinde bir aksan/kenar-ışığı olarak sızmalı (örn. ince
  Neon kontur, aksan parçacık rengi) — mutasyonun ana tasarımını değil, rarity kimliğini taşır.

---

## 7. UI Tipografi / İkonografi / Boşluk / Hiyerarşi Sistemi

`ui-designer` promptuna eklenen "RNG / Collection" bölümüyle birebir uyumlu, burada kısaca
konsolide edilir:

- **Tipografi:** `GothamBold` — rarity etiketleri ve sayılar; `Gotham`/`GothamMedium` — gövde
  metni. Süslü/oyuncak fontlar (FredokaOne, Bangers) YASAK — oyun ne korku ne saf-obby, orta
  ciddiyette bir "koleksiyon vitrini" hissi hedefler.
- **İkonografi:** rarity her zaman renk + (mümkünse) ikon/kenar-stili ile çift-kodlanır (renk
  körü erişilebilirlik) — yalnız renge güvenilmez.
- **Boşluk/hiyerarşi:** reveal overlay > roll butonu > envanter/equip/liderlik tablosu sırasıyla
  azalan görsel ağırlık. Sakin ekranlar (envanter, equip, liderlik) reveal ekranıyla asla
  yarışmaz.
- **Köşe yarıçapı:** orta (8-14px) — dostça ama çocuksu değil; reveal overlay istisna olarak daha
  güçlü/daha az yuvarlak olabilir (bkz. `ui-designer` promptu).
- **Dokunma hedefleri:** minimum 44px-eşdeğeri, Scale-tabanlı boyutlandırma zorunlu (mevcut
  `ui-designer` promptu zaten bunu bağlayıcı kılıyor).

---

## 8. Mobil ve Konsol Okunabilirlik Kısıtları

- **Mobil öncelik:** oyuncuların ~%60'ı mobil (tüm görsel agent promptlarında zaten bağlayıcı).
  Rarity renk kodu küçük ekranda da (envanter ızgarası, kalabalık zone) ayırt edilebilir kalmalı
  — bu yüzden §2'deki kontrast kuralı mobil ekran testiyle doğrulanmalı, yalnız masaüstü
  ekran görüntüsüyle değil.
- **Aura slotu + kalabalık zone:** çok sayıda oyuncu aynı anda Aura-slotlu legendary mutasyon
  sergiliyorsa (sosyal flex senaryosu tam olarak budur) partikül/ışık yükü mobilde çökebilir —
  `vfx-designer`/`lighting-director` promptlarındaki bütçe disiplini (emitter/rate tavanları)
  bu senaryoyu hesaba katmalı; LOD/mesafe-bazlı azaltma ihtiyacı doğarsa bu ayrı bir teknik görev
  olarak açılmalı (bu belge kapsamı dışı, yalnız not düşülür).
- **Konsol:** gamepad-öncelikli UI navigasyonu (MRNG-057 GamepadController zaten var) — reveal
  ekranı ve roll butonu gamepad fokus-halkasıyla net görünür olmalı; ince/düşük-kontrast fokus
  göstergeleri YASAK.
- **Metin boyutu:** minimum 14pt, tercihen 16+ (mevcut `ui-designer` kısıtı geçerli).

---

## 9. Moodboard ve Görsel Referans Açıklamaları (yazılı)

Görsel referans dosyası/URL yoktur (bu proje aşamasında dış görsel varlık toplanmadı) — aşağıdaki
yazılı açıklamalar `world-builder`/`lighting-director`/`vfx-designer` için başlangıç referansı
olarak kullanılır, kelimesi kelimesine kopyalanacak bir "stil klasörü" değil, bir hedef-his
tarifi:

- **Genel dünya hissi:** "vitrindeki koleksiyon" — bir müze/galeri sıcaklığı ile bir macera
  parkının davetkârlığı arası. Aşırı temiz/steril (tıbbi/sci-fi) değil, aşırı organik/çürümüş
  (korku) değil.
- **Roll anı hissi:** kısa, yoğun bir "spot ışığı" anı — sanki sahne bir an için o mutasyona
  odaklanıyor, sonra normale dönüyor.
- **`ember_grove` örneği (tek somut zone):** akşamüstü kor ışığı, sıcak turuncu-kırmızı ana ton,
  obsidyen/kristal yüzeyler, havada yükselen kor/kıvılcım parçacıkları — ama AŞIRI DEĞİL, ana
  odak yine de oyuncunun mutasyonu olmalı, zone kendini öne çıkarmamalı.
- **`default` zone örneği:** nötr, açık, davetkâr — "her şeyin başladığı yer", rengi/materyali
  belirgin bir tema taşımaz, diğer zonların karşılaştırma referansı.

---

## 10. Roblox Performans Bütçesiyle Uyumlu Üretim Kuralları

Mevcut agent promptlarındaki bütçe disiplinini burada TEKRARLAMIYORUZ, yalnız çapraz-referans
veriyoruz — her agent kendi bütçesini kendi promptunda takip eder:

- `vfx-designer`: emitter/rate tavanı (agent promptunda tanımlı, Game Master'dan değil kullanıcı/
  orkestratör oturumdan alınan görev-bazlı bütçe).
- `sound-designer`: toplam ses sayısı bütçesi + hacim tavanı (0.7 maksimum).
- `lighting-director`: HARD LIMITS tablosu (Atmosphere Density, Bloom, DOF vb.) — bu proje için
  DEĞİŞTİRİLMEDİ, aynen geçerli.
- `world-builder`: parça bütçesi disiplini — aynen geçerli.
- **Ek proje-spesifik kural:** legendary reveal anı, tek seferlik/kısa süreli olduğu için normal
  ambient bütçesinin ÜSTÜNDE harcama yapabilir (agent promptlarında zaten böyle not edildi) —
  ama bu harcama geri dönmeli (efekt bitince temizlenmeli), kalıcı bütçe artışına DÖNÜŞMEMELİ.

---

## 11. Yasak Görsel Yaklaşımlar

- Korku/gerilim görsel dili (düşük ışık, ürkütücü Ambient, ani karartma) — bu proje korku değil.
- Rastgele/anlamsız Neon kullanımı (rarity veya enerji anlamı taşımayan parıltı).
- Zone'a özgü "rarity rengi" icat etmek — rarity rengi HER ZAMAN `RarityConfig.luau` kanonik
  tablosundan gelir (bkz. §2).
- Reveal anıyla rekabet eden yoğun ambient VFX/ses/ışık.
- Süslü/çocuksu fontlar (FredokaOne, Bangers) — bu oyunun tonu değil.
- Foto-gerçekçi doku hedefleme çabası (Roblox'un materyal sistemiyle uyumsuz, zaman kaybı).
- Aura/FullForm slotlarının düşük rarity'de yüksek görsel yoğunlukla kullanılması (rarity-tutarlılığı
  bozar).
- Herhangi bir görsel agent'ın gameplay/DataStore/networking/security/economy koduna dokunması
  (her agent promptunda zaten ayrı ayrı yasaklandı, burada tekrar bağlayıcı olarak anılır).

---

## 12. Açıkça Kapsam Dışı Görsel Öğeler (0.6'da BEKLENMEZ)

- Yeni gameplay-etkili mutasyon özellikleri (ADR-002/CLAUDE.md: 0.1-0.5'te hiçbir mutation
  gameplay etkisi taşımaz; 0.6 salt sunum, bu kural değişmez).
- Yeni zone'ların SAYISAL olarak eklenmesi (yeni zone = yeni `ZoneConfig` verisi = kod değişikliği,
  0.6'nın "core progression eklenmesi yasak" kuralına girer) — 0.6 var olan zone'ları (şu an:
  `default`, `ember_grove`) GÖRSEL olarak üretime taşır, yeni zone icat ETMEZ.
  Yeni bir zone gerekiyorsa bu ayrı bir teknik karar/ADR gerektirir.
- Enemy/NPC/düşman sistemi (bu oyunda yok, agent promptlarındaki "enemy-designer" referansları
  zaten kaldırıldı).
- Anlatı/hikaye tetikleyici sistemi (NarrativeEngine benzeri) — bu proje anlatı-odaklı değil.
- Mobil/konsol INPUT sistemi değişiklikleri (0.6 yasağı, CLAUDE.md DEĞİŞTİRİLEMEZ SÜRÜM KURALI).
- Herhangi bir publish/mağaza/GamePass görsel varlığı olmadan gerçek parayla ilişkili görsel
  vaat (fiyat/indirim gibi ekonomi verisi UI'da yalnız `MonetizationConfig.luau`'dan okunur,
  hardcode edilmez — bu zaten `ui-designer` promptunda bağlayıcı).

---

## 13. Placeholder Değiştirme Rehberi

0.1-0.5 placeholder içeriği (basit renkli Part'lar, varsayılan Roblox materyalleri, temel
PointLight'lar) 0.6'da şu sırayla değiştirilir — bu sıra `world-builder → lighting-director →
vfx-designer → sound-designer → ui-designer → art-director` agent zincirini yansıtır:

1. `world-builder`: zone geometrisi + materyal dili (§3) uygulanır, placeholder Part'lar gerçek
   materyal/renk atamalarıyla değiştirilir (yeni geometri EKLENMEZ, var olan güncellenir).
2. `lighting-director`: zone bazlı ışık paleti (§5) + reveal-anı ışık kodu (§4) uygulanır.
3. `vfx-designer`: rarity-reveal VFX (§4, HookBus bağlantılı) + ambient zone VFX (§5, düşük
   yoğunluk) eklenir.
4. `sound-designer`: rarity-reveal ses (§4) + ambient zone sesi (§5, sakin/geri planda) eklenir.
5. `ui-designer`: mevcut fonksiyonel UI'ya §7'deki tema uygulanır — hiçbir buton/mantık
   değişmez, yalnız görsel özellikler.
6. `art-director`: tüm katmanlar birlikte gözden geçirilir, §2 kontrast kuralı ve §4 rarity-kademe
   bariz-fark kuralı özellikle denetlenir.
7. `showcase-photographer`: her zone + reveal anı için CameraPoint'lerden tanıtım görüntüsü alınır
   (yalnız world-builder CameraPoint'leri kurduktan ve önceki tüm katmanlar tamamlandıktan sonra).

**Kural:** hiçbir adım bir öncekini beklemeden başlamaz (ışık, geometri olmadan anlamsız; VFX,
ışık paleti olmadan renk uyuşmazlığı riski taşır) — ama her adım kendi görev kapsamında kalır,
önceki adımın işini yeniden yapmaz.

---

## 14. Tüm 0.6 Üretim Agent'larının Uyacağı Tutarlılık Kuralları

- **Rarity renk kodu tek kaynaklıdır** (`RarityConfig.luau`, §2) — her agent bu tabloyu okur,
  yeniden tanımlamaz.
- **Reveal anı her zaman en yüksek görsel/işitsel öncelik** (§1, §4) — hiçbir katman (zone
  ambiyansı, UI, dekorasyon) bununla rekabet etmez.
- **Donmuş hook sözleşmesi tek entegrasyon noktasıdır** (`HOOK_CONTRACT.md`, CONTRACT_VERSION=1)
  — hiçbir agent yeni hook ID icat etmez veya paralel bir tetikleme mekanizması kurmaz; eksik
  görülen bir hook (örn. rarity-bazlı `AUDIO_REVEAL_*`) varsa mevcut `VFX_REVEAL_*` payload'ındaki
  `rarityId`'yi tetik sinyali olarak kullanır veya bunu bir ADR ihtiyacı olarak raporlar.
- **Zone teması mutasyon ailesinden türetilir** (§1, §5) — icat edilmiş rastgele tema değil.
  Yeni zone açma kararı bu belgenin değil, ayrı bir teknik/ADR kararının konusudur (§12).
- **Performans bütçesi disiplini** (§10) her agent'ın kendi promptunda zaten bağlayıcı — bu
  belge yalnız çapraz-referans sağlar, bütçe sayılarını burada TEKRAR TANIMLAMAZ (tek kaynak
  ilkesi, çelişki riskini önler).
- **Hiçbir 0.6 agent'ı canlı oyun implementasyonunu (kod, DataStore, networking, security,
  economy) değiştirmez** — bu, her agent promptuna MRNG-090/091/092/094 kapsamında zaten
  eklendi, burada proje-çapında bir üst-kural olarak teyit edilir.
- **Mobil-öncelik her zaman masaüstü şıklığından önce gelir** (§8) — bir tasarım kararı mobilde
  çalışmıyorsa, masaüstünde ne kadar etkileyici olursa olsun reddedilir.

---

## 15. İmza Şekil Dili (Signature Shape Language)

Kuzey yıldızının ("kristal-kesim numune galerisi") somut geometrik karşılığı. Her üretim
kategorisi için TEK bir tekrarlayan form ailesi — jenerik dikdörtgen kutular, rastgele fantezi
harabe kalıntıları, ve standart Roblox toolbox estetiği (varsayılan Part/Wedge yığınları, hazır
"kale/mağara" asset paketleri) YASAKTIR (bkz. §21).

| Kategori | İmza form | Yasak alternatif |
|---|---|---|
| **Mimari** | Kesik-yüzeyli (faceted) düz paneller — büyük yüzeyler tek bir eğri yerine çok sayıda düz, açılı yüzeyden oluşur (kesilmiş mücevher mantığı, primitive Part'larla yaklaşık olarak inşa edilir: WedgePart açılarıyla çok-yüzeyli duvar/kolon segmentleri) | Düz dikdörtgen kutu bina; rastgele harabe/kale taşı |
| **Podyumlar** (showcase, roll istasyonu) | Alttan yukarı daralan, kesik-yüzeyli kristal kaide — üstte düz bir sergi yüzeyi, kenarları faceted | Düz silindir sütun; jenerik "trophy stand" mesh'i |
| **Portal / zone girişleri** | Büyük kesik-yüzeyli kemer/çerçeve — bir mücevrenin kenarından bakılmış hissi verir, geçiş noktasında net bir "eşik düzlemi" (bkz. §20 ember_grove mockup) | Düz taş kemer; mağara ağzı; ışıksız boşluk |
| **UI çerçeveleri** | Kesik-köşeli (chamfered/faceted corner) paneller — standart tam-yuvarlak köşe (UICorner tam radius) YERİNE köşelerden birer açılı kesim (bkz. §7'deki 8-14px yarıçap kuralı, bu kesikli köşeyle BİRLİKTE kullanılır, onun yerine değil) | Tam yuvarlak "app" tarzı kartlar; keskin dik köşe kutular |
| **Mutasyon sergi elemanları** | Mutasyonu saran ince kesik-yüzeyli cam/kristal vitrin hacmi (bkz. §16 Specimen Ring motifiyle birlikte) | Düz cam kutu; boş zemin üstünde asılı obje |
| **Rarity reveal çerçevesi** | Mutasyondan dışa doğru genişleyen kesik-yüzeyli/faceted ışık patlaması (rarity rengiyle, §4 tablosuna göre yoğunluk artan) | Jenerik yuvarlak parlama/bloom; rastgele parçacık bulutu |
| **Çevresel objeler** (işaret, sandık, aydınlatma armatürü) | Küçük ölçekte de aynı kesik-yüzey dili — armatür gövdeleri, işaret levhaları, dekoratif objeler hep faceted kenarlar taşır (tutarlılık, bkz. §21 "her yüzey eşit detay" yasağıyla ÇELİŞMEZ: küçük objeler BASİT faceted formlar, karmaşık detay değil) | Rastgele fantezi obje seçimi; tema dışı toolbox varlıkları |

**Uygulama kuralı:** faceted form primitive Part + WedgePart kombinasyonlarıyla inşa edilir
(Roblox'ta custom mesh gerektirmez, `world-builder`'ın var olan primitive-inşa disiplinine
uyar) — yalnız yüksek-detay sergi parçaları (podyum, portal) için `generate_mesh`/`insert_asset`
değerlendirilebilir (mevcut MRNG-063 "Mutation asset pass" kapsamı, bu belgenin kapsamı DIŞI).

---

## 16. Tekrarlayan İmza Motifleri (2-3, dünya/UI/reveal/showcase'de tutarlı)

Kuzey yıldızının "rarity renkli ışık halesi" ifadesinin somutlaştığı, HER YERDE tutarlı kalması
gereken üç motif. Yeni lore/gameplay eklemez — yalnız görsel dilbilgisi kurar:

1. **Specimen Ring (Numune Halkası)** — mutasyonu çevreleyen ince, rarity-renkli parlayan bir
   halka/çember. Görünüm yerleri: reveal anında mutasyonun etrafında (§4, §20), envanter
   kartlarında ikon çerçevesi olarak (§7, yalnız Epic+ kartlarda — §20 mockup #4), showcase
   podyumunda mutasyonun tabanında (§20 mockup #5), roll istasyonunun zemininde (nötr/sönük,
   yalnız aktif roll sırasında rarity rengine döner — §20 mockup #1-2). **Bu, §4 tablosundaki
   ışık/VFX kademesinin GÖRÜNÜR biçimidir, ayrı bir efekt DEĞİLDİR.**

2. **Facet Seam (Kesim Dikişi)** — mimari/podyum/UI panel kenarlarını izleyen ince parlayan
   çizgiler (§15'teki faceted geometrinin kesim hatları). Nötr halde soluk/neredeyse görünmez;
   bir mutasyon o alanda sergilenirken veya reveal anında rarity rengine döner. Görünüm yerleri:
   podyum kenarları, portal çerçeve hatları, UI panel kenarları (§7'deki kesik-köşe kuralıyla
   birlikte), roll istasyonu plinth'i (§20 mockup #2, yalnız Epic+'ta aktif).

3. **Catalogue Mark (Katalog İşareti)** — küçük, kazınmış/işlenmiş bir müze-etiketi tarzı
   rozet/numara işareti. Görünüm yerleri: showcase podyum tabanında küçük plaket (§20 mockup #5),
   envanter kartlarının köşesinde küçük rarity-rank işareti (§7), zone giriş kemerlerinde küçük
   bir zone-kimlik markası (dekoratif, gameplay verisi TAŞIMAZ — `ZoneConfig.luau`'daki
   `displayName`'i TEKRARLAR, yeni veri İCAT ETMEZ).

**Gürültü olmama kuralı:** üç motif de HER ZAMAN görünür DEĞİLDİR — Specimen Ring ve Facet Seam
nötr durumda söner/sönükleşir, yalnız bir mutasyon veya rarity bağlamı aktifken canlanır.
Catalogue Mark her zaman küçük ve ikincil kalır (asla birincil odak değildir). Bu, §21'deki
"her yüzeye eşit detay" ve "anlamsız parlayan halka" yasaklarıyla ÇELİŞMEZ çünkü motiflerin
canlanması HER ZAMAN rarity/mutasyon bağlamına bağlıdır, dekoratif/rastgele değildir.

**BAĞLAYICI NETLEŞTİRME (kullanıcı onayıyla birlikte, 2026-07-21) — Specimen Ring/hale SÜREKLİ
DEĞİL, bir SUNUM ARACIDIR:** rarity-renkli hale ve Specimen Ring, normal dünya gezinmesinde her
oyuncunun veya ekipli mutasyonun etrafında SÜREKLİ AÇIK bir halka/parıltı OLAMAZ — bu, §21'deki
"anlamsız parlayan halka" yasağının ihlali olurdu. Bu motifler YALNIZ şu **kontrollü sunum
anlarında** görünür:
- roll reveal anı (§4, §20 mockup #2),
- showcase podyumu (§20 mockup #5),
- uygun bağlamdaki envanter sunumu (§7, §20 mockup #4 — yalnız kart üzerinde, karakterin
  kendisinde DEĞİL),
- roll istasyonu çerçevelemesi (§17, §20 mockup #1-2),
- kontrollü Epic/Legendary sunum anları (§4 tablosu, `CAMERA_RARITY_FOCUS` ile eşleşen anlar).

Normal oyun içi gezinmede (bir oyuncu ekipli mutasyonuyla dünyada dolaşırken) Specimen Ring/hale
KAPALI kalır — mutasyonun kendisi (materyal, rarity-renkli aksan/kenar-ışığı, §6) görünür kalır,
ama etrafında sürekli yanan ayrı bir halka objesi OLUŞTURULMAZ. `vfx-designer`/`lighting-director`
promptlarının mevcut "yalnız motive edilmiş ışık" ve "budget disiplini" kuralları zaten bunu
destekler — bu netleştirme onları GÜÇLENDİRİR, çelişmez.

---

## 17. Default Zone Kimliği (Genişletilmiş — §5'i tamamlar, çelişmez)

§5, `default` zone'un ("Ana Alan" — `ZoneConfig.luau`'daki gerçek `displayName`, burada
DEĞİŞTİRİLMEDİ) nötr/kısıtlanmamış karşılaştırma referansı olması gerektiğini belirtiyordu.
"Nötr" burada "dekorasyonsuz lobi" ANLAMINA GELMEZ — aşağıdaki somut kimlik bu boşluğu doldurur:

- **Mimari karakter:** §15'teki kesik-yüzeyli/faceted dil, default zone'da en SAF haliyle
  uygulanır — hiçbir zone-teması (ember_grove'un magma/kor rengi gibi) karışmaz, yalnız nötr
  taş/beton-tonu faceted paneller + cam/kristal aksanlar (§3 materyal hiyerarşisi).
- **Merkezi landmark:** zone'un ortasında, büyük bir kubbeli/rotunda-tarzı yapı altında,
  oyunun roll istasyonunun KENDİSİ oturur — landmark ayrı bir dekoratif obje DEĞİL, çekirdek
  oyun mekaniğinin mimari olarak yüceltilmiş halidir (bu, kuzey yıldızının "keşif anının
  etrafına kurulmuş" ifadesinin doğrudan karşılığı).
- **Oyuncu spawn kompozisyonu:** oyuncu, merkezi kubbeye bakacak şekilde spawn olur — ilk kare
  doğrudan roll istasyonunu ve onu çevreleyen açık meydanı gösterir, dekorasyonsuz boş bir
  koridor veya lobi DEĞİL (bkz. §20 mockup #1).
- **Roll-alanı kompozisyonu:** roll istasyonu kubbenin tam altında, kesik-yüzeyli bir plinth
  üzerinde, zemine gömülü Specimen Ring motifiyle çevrili.
- **Showcase yerleşimi:** showcase podyumları meydanın çevresinde (perimeter) sıralanır —
  görünür ama merkezi roll istasyonundan İKİNCİL (kuzey yıldızının odak hiyerarşisi §1/§4 ile
  tutarlı).
- **Zone girişi işlemi:** diğer zonlara (örn. `ember_grove`) geçiş, meydanın kenarlarındaki
  faceted kemer-portallar üzerinden olur; her portal hedef zonun materyal/renk kimliğinden
  HAFİF bir ipucu taşır ama baskın değildir (§5, §20 mockup #3 ile tutarlı).
- **Arkaplan silüeti:** uzakta, yumuşak bulanık kristal/kesik-yüzeyli tepe/kule silüetleri —
  derinlik verir ama detay yarışına GİRMEZ (§21 "her yüzey eşit detay" yasağı).
- **Ambiyans hareketi:** ışık huzmelerinde yavaşça süzülen ince toz/parçacık motları (çok
  kısıtlı yoğunlukta, `vfx-designer` promptundaki restraint ilkesiyle tutarlı) — yoğun parçacık
  alanları YOK (§21 "boş zeminleri parçacıkla gizleme" yasağı).
- **Materyal dengesi:** ~%70 nötr SmoothPlastic/Concrete-tonu mimari, ~%20 cam/kristal aksan
  yüksek noktalarda (kubbe, portal çerçeveleri), ~%10 metal kenar/dikiş detayı (§3 hiyerarşisiyle
  birebir tutarlı).

---

## 18. Müze/Galeri vs Laboratuvar Sınırı

Sonuç HER ZAMAN küratörlü/koleksiyonluk hissi vermeli, klinik/tıbbi/steril/korku-yönelimli
DEĞİL. Bu ayrım net değilse §15-17'deki faceted/kristal dil yanlışlıkla bir "bilim
laboratuvarı" veya "araştırma tesisi" gibi okunabilir — bu KESİNLİKLE yasaktır (§11 ile
tutarlı, korku/klinik bu oyunun tonu değil).

| Boyut | Müze/Galeri (DOĞRU yön) | Laboratuvar/Klinik (YASAK yön) |
|---|---|---|
| Işık | Sıcak, yönlü spot ışığı (jewelry-display mantığı, §19 ref #2) | Soğuk, düz, gölgesiz floresan |
| Sergileme kabı | Kesik-yüzeyli kristal vitrin, sıcak podyum | Cam kavanoz/tüp, formaldehit görüntüsü |
| Materyal | Sıcak Metal/Wood taban + soğuk Glass/kristal üst (dengeli karışım) | Tamamen beyaz fayans/steril Metal |
| İşaretleme | Müze-plaketi tarzı Catalogue Mark (§16), küçük ve zarif | Klinik uyarı/biohazard işaretleri |
| Renk paleti | Sıcak-nötr taban + rarity aksanları (§2) | Soğuk beyaz/yeşil-gri klinik ton |
| Ses/atmosfer | Sakin, davetkâr ambiyans (§4 "ambient stays subordinate") | Elektronik cihaz sesi, alarm/bip tonları |
| Duygu hedefi | "Değerli bir şey sergileniyor, ona bakmak isterim" | "Buradan çıkmak istiyorum" veya "burası steril" |

**Test sorusu (her yeni üretim kararında sorulur):** "Bu bir mücevher/müze vitrini gibi mi
hissettiriyor, yoksa bir tıbbi numune kabı gibi mi?" İkinci cevap çıkarsa tasarım reddedilir.

---

## 19. Görsel Referans Panosu

Görsel dosya/URL YOKTUR (§9'da zaten belirtildi) — aşağıdaki 10 referans, GERÇEK DÜNYA estetik
kategorileridir (belirli bir oyun/marka değil — telif hakkı taşıyan varlıkların doğrudan
kopyalanması YASAK, bu referanslar yalnız yön göstericidir). Her biri "ödünç alınacak" ve
"kopyalanmayacak" ayrımıyla verilir.

**Dünya ve Mimari**
1. *Doğa tarihi müzesi mineral/mücevher salonu* (rotunda mimarisi, radyal podyum düzeni) —
   ÖDÜNÇ ALINACAK: kubbeli rotunda ölçeği, merkezden-dışa podyum yerleşimi, sıcak galeri ışığı.
   KOPYALANMAYACAK: gerçek müze tabelası/tipografisi, gerçek kurum adları/logoları.
2. *Kuyumcu vitrin mağazası* (kesik-yüzeyli cam kabinler, tek objeye dramatik spot ışığı) —
   ÖDÜNÇ ALINACAK: obje-başına spot ışığı mantığı, faceted vitrin formları. KOPYALANMAYACAK:
   lüks marka logoları/işaretleri.

**Materyal ve Işık**
3. *Kesilmiş mücevher makro fotoğrafçılığı* (faceted kırılma, iç ışık saçılımı) — ÖDÜNÇ
   ALINACAK: Rare+ materyallerde kesim-kenarı ışık vurgusu mantığı. KOPYALANMAYACAK:
   foto-gerçekçi render hedefi (Roblox'ta imkansız/gereksiz, §3 yasağıyla tutarlı).
4. *Planetaryum/gözlemevi kubbe içi* (merkezi bir noktadan yumuşak radyal ışık düşüşü) —
   ÖDÜNÇ ALINACAK: default zone'un merkezi kubbesi için ışık-düşüş mantığı (§17). KOPYALANMAYACAK:
   yıldız haritası/uzay teması (marka dışı).

**UI**
5. *Koleksiyon kartı oyunlarındaki foil/rarity kenarlık kademesi* (rarity arttıkça kenarlık
   karmaşıklığı artar) — ÖDÜNÇ ALINACAK: §7/§16'daki kart kenarlık-kademesi mantığı.
   KOPYALANMAYACAK: herhangi bir spesifik kart oyununun tam kenarlık sanatı/logosu.
6. *Müze obje-etiketi tipografisi* (küçük harf, katalog-numarası kuralı) — ÖDÜNÇ ALINACAK:
   §16 Catalogue Mark motifinin kaynağı, etiket hiyerarşisi. KOPYALANMAYACAK: gerçek kurum
   adları/armaları.

**Rarity Reveal ve VFX**
7. *Gacha-tarzı çekiliş/reveal spot ışığı kuralı* (ışık konisi daralarak objeye odaklanır,
   kademeye göre artar — tür-geneli bir konvansiyon, belirli bir oyun DEĞİL) — ÖDÜNÇ ALINACAK:
   §4'teki kademe-artan ışık/kamera/VFX yapısı. KOPYALANMAYACAK: herhangi bir spesifik oyunun
   tam parçacık/ışın varlığı.
8. *Aurora/ışık-şeridi fotoğrafçılığı* (yumuşak, kurdele gibi hareket eden renkli ışık) —
   ÖDÜNÇ ALINACAK: Legendary kademesinde renk-şeridi hareket kalitesi (§4). KOPYALANMAYACAK:
   gökyüzü/aurora arkaplanı (marka dışı, odağı bölerdi).

**Mutasyon Okunabilirliği**
9. *24px'te okunacak şekilde tasarlanmış silüet-ikon sistemleri* — ÖDÜNÇ ALINACAK: envanter
   ölçeğinde mutasyon ikonları için silüet-öncelikli okunabilirlik disiplini (§6, §8).
   KOPYALANMAYACAK: herhangi bir spesifik ikon paketinin tam glif'leri.
10. *Aksiyon figürü/koleksiyon ürün fotoğrafçılığı* (tek-obje temiz ışık, düz kontrastlı
    arkaplan) — ÖDÜNÇ ALINACAK: showcase podyumu için obje-izolasyon ışık mantığı (§20 mockup
    #5). KOPYALANMAYACAK: paket/kutu tasarım öğeleri.

---

## 20. Sahne Mockup Spesifikasyonları (yazılı kompozisyon)

Her biri kamera çerçevelemesi, hiyerarşi, odak noktası, ışık vurgusu, rarity-renk kullanımını
tanımlar. Diyagram değil, yazılı kompozisyon — `world-builder`/`lighting-director`/`ui-designer`/
`showcase-photographer` için doğrudan üretilebilir bir brief.

### #1 — Default Zone Oyuncu Spawn Görünümü
- **Kamera çerçevesi:** oyuncu merkezi rotundadan ~30 stud uzakta spawn olur, üçüncü-şahıs
  kamera oyuncunun arkasında; kubbe kareın üst üçte-birini doldurur, roll istasyonu göz
  hizasında tam merkezde.
- **Hiyerarşi:** rotunda/roll istasyonu (birincil) > çevredeki showcase podyumları (ikincil,
  kare kenarlarında) > uzaktaki zone-girişi kemerleri (üçüncül, bulanık arkaplan).
- **Odak noktası:** kubbe altındaki roll istasyonu.
- **Işık vurgusu:** kubbe tepesinden roll istasyonuna tek yumuşak ışık huzmesi; diğer alanlarda
  nötr/sıcak-nötr dolgu ışık.
- **Rarity-renk kullanımı:** YOK (henüz roll yapılmadı) — Specimen Ring motifi yalnız nötr
  beyaz/gri tonda, sönük.

### #2 — Roll-Reveal Anı
- **Kamera çerçevesi:** dar, mutasyona yakın çekim; Epic/Legendary'de `CAMERA_RARITY_FOCUS`
  kamerayı daha da içeri çeker ve kısa süre kilitler; düşük kademelerde normal roll-istasyonu
  çerçevesi korunur.
- **Hiyerarşi:** Epic/Legendary'de mutasyonun kendisi kare alanının >%50'sini kaplar; Specimen
  Ring motifi onu çerçeveleyen bir sınır olarak görünür.
- **Odak noktası:** mutasyon objesi, merkezde, bilinçli olarak karartılmış/desatüre arkaplana
  karşı izole (arkaplan parlaklığı reveal sırasında bastırılır — obje anında okunur).
- **Işık vurgusu:** §4 tablosuna göre kademe-ölçekli ışık nabzı, mutasyonun üstünden/arkasından
  gelir, silüeti kenar-ışığıyla vurgular.
- **Rarity-renk kullanımı:** Specimen Ring parlaması + ışık nabzı tonu + (Epic+) roll istasyonu
  plinth'indeki Facet Seam çizgileri hep rarity rengiyle tam doygunlukta yanar.

### #3 — Ember_grove Girişi
- **Kamera çerçevesi:** oyuncu default zone'dan faceted bir kemer-portala yaklaşır; kemer,
  ötesindeki sıcak turuncu-kırmızı ışığı bir çerçeve gibi sarar, uzaktan net bir "eşik" okuması
  oluşturur.
- **Hiyerarşi:** kemer silüeti (birincil, kareyi çerçeveler) > ötesindeki kor-ışıklı iç mekanın
  ipucu (ikincil, tema tanıtır) > default zone'un nötr zemini ön planda (üçüncül, bağlam verir).
- **Odak noktası:** kemer açıklığının kendisi, henüz zonun tamamı DEĞİL (tam açılım eşiği
  geçtikten sonra).
- **Işık vurgusu:** kemerin default-zone tarafı soğuk/nötr, kor ışığı TAM eşik düzleminde
  başlar — görünür bir sıcaklık kesimi.
- **Rarity-renk kullanımı:** YOK — girişler yalnız zone kimliği taşır, rarity sinyaliyle
  ASLA çakışmaz (§5/§11'in korunan kuralı).

### #4 — Envanter Ekranı
- **Kamera çerçevesi:** N/A (UI) — kart ızgarası, kaydırılabilir grid.
- **Hiyerarşi:** rarity-renkli kart kenarlığı > mutasyon silüet ikonu (kart merkezi) > mutasyon
  adı etiketi (alt) > rarity metin etiketi (en küçük, köşe).
  Epic+ kartlarda kart çerçevesinde Specimen Ring mikro-ikonu, Rare+ kartlarda köşede Facet
  Seam aksanı görünür (kademeli görsel artış, §16).
- **Odak noktası:** oyuncunun seçtiği/üzerine geldiği kart — hafifçe büyür, diğerleri
  hafif söner/desatüre olur (§7 "sakin ekranlar reveal ile yarışmaz" kuralı).
- **Işık vurgusu:** N/A (düz UI) ama kart "materyali" ışıklanmış gibi okunur — ince gradient/
  parlaklık, §3 materyal hiyerarşisiyle tutarlı.
- **Rarity-renk kullanımı:** kenarlık rengi = kanonik rarity rengi (§2); Specimen Ring/Facet
  Seam mikro-motifleri yalnız üst kademelerde görünür (kademeli artış, jenerik değil).

### #5 — Mutasyon Showcase Podyumu
- **Kamera çerçevesi:** `showcase-photographer` CameraPoint'i — podyuma 3/4 açı, sergilenen
  mutasyon (mankende veya havada) merkezde, podyum tabanı kareın alt üçte-birinde görünür.
- **Hiyerarşi:** sergilenen mutasyon (birincil) > kesik-yüzeyli podyum/kaide (ikincil, alttan
  çerçeveler) > podyum üzerindeki Catalogue Mark plaketi (üçüncül, küçük, yalnız yakından
  okunur) > arkaplan zonu (dördüncül, yumuşak bulanık).
- **Odak noktası:** mutasyonun kendisi, derinlik-alanı/arkaplan desatürasyonuyla izole edilir
  (§19 ref #10 obje-izolasyon mantığı).
- **Işık vurgusu:** üstten-önden tek dramatik spot (§19 ref #2 kuyumcu mantığı), rarity
  rengiyle eşleşen bir kenar-ışığı silüeti arkaplandan ayırır.
- **Rarity-renk kullanımı:** kenar-ışığı + podyum tabanındaki Specimen Ring parlaması + podyum
  gövdesindeki Facet Seam aksanları hep rarity renginde; podyumun kendi YAPI materyali nötr
  kalır (§3 "zemin asla mutasyonla materyal-yoğunluğu yarışına girmez" kuralı).

---

## 21. Genişletilmiş Anti-Generic Kurallar (§11'i güçlendirir)

§11'deki yasaklara EK olarak, aşağıdakiler AÇIKÇA ve İSİMLENDİRİLEREK yasaktır:

- **Karışık Roblox toolbox estetiği** — farklı hazır asset paketlerinden (kale + sci-fi +
  anime karışımı gibi) rastgele obje toplama YASAK; her obje §15'teki tek imza şekil diline
  uymalı, hiçbir üretim kararı bu dil dışına çıkarak tema tutarlılığını bozamaz.
- **Rastgele fantezi harabe kalıntıları** — "eski taş kalıntı" jenerik fantezi klişesi bu
  oyunun teması DEĞİL; §15'teki faceted/kristal dil dışında bir mimari dil YASAK.
- **Simulator-tarzı gökkuşağı dağınıklığı** — çok sayıda rastgele renkli, tema-dışı parlak
  obje/parçacık yığını (tipik "simulator" jenerik estetiği); rarity renk kodu (§2) DIŞINDA
  hiçbir renk sistemi baskın olamaz.
- **Aşırı yüzen metin** — sürekli görünür, gameplay dışı dekoratif kayan/yüzen metin efektleri
  YASAK; metin yalnız §7'deki UI hiyerarşisi içinde, işlevsel bağlamda görünür.
- **Anlamsız parlayan halkalar** — Specimen Ring motifi (§16) YALNIZ rarity/mutasyon bağlamında
  aktif olur; bağlamsız, salt dekoratif amaçlı parlayan halka/çember objeleri YASAK.
- **Rarity/mutasyon enerjisiyle ilgisiz dekoratif Neon** — §3'te zaten yasaklı, burada tekrar
  bağlayıcı olarak anılır: Neon SADECE rarity aksanı veya mutasyon enerjisi anlamı taşıdığında.
- **Her yüzeye eşit detay dağıtımı** — birincil odak yüzeyleri (roll istasyonu, reveal alanı,
  showcase podyumları) YÜKSEK detay; ikincil/arkaplan yüzeyler (uzak duvarlar, zemin, tavan)
  BİLİNÇLİ OLARAK daha düşük detay — bu, §1/§4'teki odak-hiyerarşisi kuralının mimari
  karşılığıdır. Her duvara aynı özenle detay eklemek odağı dağıtır ve performans bütçesini
  (§10) gereksiz yere tüketir.
- **Büyük boş zeminleri parçacıkla gizleme** — geniş, tasarlanmamış boş alanları yoğun ambient
  parçacık/sis ile "doldurmaya çalışmak" YASAK; boş alan varsa ya kompozisyonel olarak
  KASITLI negatif alan olarak tasarlanır (bkz. `art-director` promptundaki negatif-alan
  disiplini) ya da geometri/podyum eklenerek doldurulur — parçacık PATCH değil.
- **İlgisiz stillerde UI panelleri** — her UI paneli §7 ve §15'teki kesik-köşe/faceted dilini
  ve §2 renk paletini kullanır; farklı ekranlarda (envanter vs equip vs liderlik) FARKLI bir
  UI dili/stil ailesi kullanmak YASAK (§7'deki "tüm ekranlar tek tasarımcı dokunmuş gibi
  hissettirmeli" ilkesiyle tutarlı).

---

## Sonraki Adım

**ONAYLANDI (2026-07-21).** Bu belge (v2 + Specimen Ring/hale netleştirmesiyle) artık 0.6'nın
dondurulmuş görsel otoritesidir. Uygulama `docs/planning/15_0_6_EXECUTION_ORDER.md`'deki
kullanıcı kararı sırasına ve inceleme kapılarına göre ilerler: MRNG-061+062 → DUR → MRNG-063+064
→ DUR → MRNG-065-067 → DUR → MRNG-068-071 → DUR → MRNG-072-074 → DUR (0.6 final kapanış).
