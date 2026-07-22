# 18. 0.7 Economy Simulation and Balance Gate Spec (MRNG-077)

Statü: PLANLAMA. Bu belge SAYI FİNALİZE ETMEZ — yapıyı ve simülasyon metodolojisini tanımlar.
Kesin sayılar MRNG-077'nin GERÇEK çalışmasında (`tools/economy_sim.luau` üzerinden) üretilir ve bu
belgeye SONRADAN eklenir. Hiçbir `EconomyConfig.luau` değeri bu belgeyle DEĞİŞMEDİ.

## 1. Neden yeni bir formül gerekiyor (mimari düzeltme)

`docs/planning/17_0_7_MASTER_PLAN.md` §"Mimari temel bulgular #2"de belgelendiği gibi, mevcut
`LuckMath.computeForLevel` (`LuckMath.luau:23-35`) formülü **DOĞRUSAL**:

```
rankBonus = (tier.rank - 1) * LUCK_BONUS_PER_LEVEL * luckLevel   -- LUCK_BONUS_PER_LEVEL = 0.02
```

Azalan-getiri YOK, matematiksel sert tavan YOK (yalnız `Luck` upgrade track'inin kendi
`maxLevel=20`'si örtük bir üst sınır sağlıyor). Proposal'ın "zone bonusları mevcut LuckMath
deseniyle azalan-getiri kullanmalı" ifadesi bu yüzden YANLIŞ bir öncüle dayanıyordu — zone-bonus
formülü GERÇEKTEN yeni ve genuinely azalan-getirili tasarlanmalı.

**Mevcut Luck upgrade track'i (`rankBonus` formülü) DEĞİŞMEZ** — yalnız zone (ve potion) bonusu
için AYRI, additive bir terim eklenir.

## 2. Önerilen birleşik formül iskeleti (sayılar TBD — MRNG-077)

```
effectiveBonus(rank, luckLevel, zoneBonusFraction, potionBonusFraction)
  = (rank - 1) * [
      LUCK_BONUS_PER_LEVEL * luckLevel                          -- MEVCUT, değişmez
      + zoneBonusTerm(zoneBonusFraction)                        -- YENİ, azalan-getiri+sert-tavan
      + potionBonusTerm(potionBonusFraction)                    -- YENİ, azalan-getiri+sert-tavan
    ]
```

`zoneBonusTerm` ve `potionBonusTerm` için aday fonksiyon ailesi (MRNG-077'de seçilecek/kalibre
edilecek):

- **Sert-tavanlı doğrusal:** `min(k * level, cap)` — basit, denetlenebilir, ama "azalan getiri"
  tam anlamıyla sağlamaz (yalnız kesme noktası var).
- **Logaritmik yaklaşım:** `cap * (1 - 1/(1 + k * level))` — gerçek azalan-getiri, `level→∞`
  iken `cap`'e yaklaşır, hiç aşmaz. **Önerilen aday** (proposal'ın "azalan getiri VE sert üst
  sınır" ikili gereksinimini TEK formülle karşılar).
- **Kademeli/tablo-bazlı:** her zone/potion seviyesi için sabit bir tablo (LuckMath'in kendi
  `computeForLevel` desenine daha yakın, önbelleklenebilir) — MRNG-077 performans/basitlik
  karşılaştırması yapar.

**Bağlayıcı kısıt (proposal §4, DEĞİŞMEZ):** zone/potion/upgrade Luck SAF ÇARPIMSAL
BİRLEŞTİRİLMEZ — yukarıdaki iskelet zaten additive (toplama), bu kural yapısal olarak
korunuyor. MRNG-077 yalnız katsayıları (`k`, `cap`) kalibre eder, toplama modelini DEĞİŞTİRMEZ.

## 3. Gösterilen=gerçek odds parite gereksinimi (ADR-005)

`RNGEngine.roll` VE `RNGShared.getAllOdds` AYNI `effectiveBonus` fonksiyonunu AYNI girdilerle
çağırmalı (bkz. master plan MRNG-082). Bu, formülün **hem client hem server derlenebilir bir
Shared modülde** yaşaması gerektiği anlamına gelir (mevcut `LuckMath.luau` konumu, `Replicated
Storage/Shared` — DOĞRU yer, genişletilecek).

**Test gereksinimi (MRNG-082'nin otomatik testi):** her `(luckLevel, zoneId, potionState)`
kombinasyonu için `RNGShared.getTierProbability(...) == (RNGEngine'in fiilen kullandığı ağırlık)`
property-test'i — bu belge bu testin VAR OLMASINI zorunlu kılar, kodu yazmaz.

**Bağlayıcı ek gereksinimler (kullanıcı kararı, 2026-07-22):** İKİNCİ bir RNG sistemi
OLUŞTURULMAZ — tek pipeline (mevcut `LuckMath`/`RNGEngine`/`RNGShared` genişletilir). Geliştirme
diagnostikleri (`DevTools` deseni) her ara katkıyı (base luck, zone bonus, potion bonus, pity)
AYRI AYRI göstermelidir — yalnız nihai birleşik değeri değil.

## 4. Zone kilit-eşiği aday bileşenleri (proposal §"Zone requirements")

MRNG-077'nin sayısal olarak dolduracağı tablo iskeleti:

| Bileşen | Ember Grove (ilk kilit) için önerilen ağırlık | Sonraki zone'lar |
|---|---|---|
| Roll sayısı | Birincil aday (basit, her oyuncu doğal olarak biriktirir) | Katkıda bulunabilir |
| Koleksiyon keşfi | İkincil aday | Katkıda bulunabilir |
| Önceki-zone tamamlama | Ember Grove'da YOK (ilk zone, önceki yok) | Zorunlu bileşen |
| Shards | Ember Grove'da ÖNERİLMİYOR (P2W hissi riski) | Değerlendirilebilir, düşük ağırlık |
| Luck seviyesi | Ember Grove'da ÖNERİLMİYOR (dolaylı, kafa karıştırıcı) | Değerlendirilebilir |
| Hedef/kilometre taşı | Değerlendirilebilir (DailyService objektif deseniyle tutarlı) | Katkıda bulunabilir |

**Bağlayıcı kısıt (kullanıcı talimatı):** "Avoid excessive compound requirements for the first
unlock" — Ember Grove için ÖNERİ: **TEK bileşen** (roll sayısı VEYA koleksiyon keşfi, ikisi
BİRDEN değil). MRNG-077 kesin sayıyı (`tools/economy_sim.luau` ile ortalama oyuncunun kaç
dakika/roll'da eşiğe ulaştığını simüle ederek) belirler — "düşük sürtünmeli erken ilerleme"
(proposal §4) hedefine göre kalibre edilir.

## 5. Upgrade track güvenlik değerlendirmesi (MRNG-077'nin karar vereceği)

| Track | Risk | MRNG-077'nin cevaplaması gereken soru |
|---|---|---|
| Shard Gain | **YÜKSEK** — roll başına Shard çarpanı, daha fazla Shard → daha hızlı Upgrade → daha fazla Shard (kendi-kendini-büyütme) | Sert üst-çarpan sınırı (ör. maksimum ×1.5) simülasyonda 1 haftalık oyuncu için enflasyonu makul bandın içinde tutuyor mu? |
| Potion Duration | DÜŞÜK (Potion sisteminin kendisi kadar güvenli) | Potion sistemi olmadan track anlamsız — bağımlılık sırası MRNG-084 Potion'dan SONRA mı doğrulanıyor? |
| Potion Strength | DÜŞÜK-ORTA (potion'ın kendi gücünü çarpıyor, potion zaten süreli) | Potion Strength × Potion Duration bileşimi kontrolsüz mü büyüyor? |
| Auto-Roll Eligibility | Flag kapalıyken RİSK YOK (yapısal olarak erişilemez) | **KARAR VERİLDİ (kullanıcı, 2026-07-22): ERTELENDİ (0.8+).** Ayrı ürün kararı gerekiyor — MRNG-077 bu track için EKONOMİK İSKELET DAHİL hiçbir simülasyon çalıştırmaz. |
| Zone Progression Support (sınırlı) | ORTA — zone kilit felsefesini ("kalıcı, roll/keşif temelli") ihlal etme riski | **KARAR VERİLDİ (kullanıcı, 2026-07-22): ERTELENDİ (0.8+).** Kalıcı zone-unlock koşullarını trivialize etme riski nedeniyle 0.7'de değerlendirilmez — MRNG-077 bu track için simülasyon ÇALIŞTIRMAZ. |

**Karar formatı:** MRNG-077, kalan track'ler (Shard Gain, Potion Duration, Potion Strength) için
`GÜVENLİ (0.7'ye dahil)` / `ERTELENDİ (0.8+)` / `YASAK (asla)` etiketi + gerekçe yazar; Auto-Roll
Eligibility ve Zone Progression Support için karar YUKARIDA zaten kullanıcı tarafından verildi,
MRNG-077 bunları yeniden açmaz.

## 6. Potion değer aralıkları (aday, MRNG-077 kalibre eder)

| Potion | Etki alanı | Aday mekanizma |
|---|---|---|
| Luck Potion | `effectiveBonus`'a potion terimi ekler | §2 formülü |
| Roll Speed Potion | `Config.ROLL_COOLDOWN_SECONDS`'ı geçici azaltır | Sert alt-sınır (aşırı hızlı roll spam riskine karşı — RateLimiter ile TUTARLI kalmalı) |
| Shard Gain Potion | `EconomyConfig.SALVAGE_VALUE_BY_RARITY` çarpanı | Sert üst-çarpan (Shard Gain upgrade ile BİRLEŞTİĞİNDE toplam enflasyon simülasyonu ZORUNLU) |

**Onaylı 0.7 ilk-tur Potion tipleri (kullanıcı kararı, 2026-07-22): Luck Potion, Roll Speed
Potion, Shard Gain Potion — YALNIZ bu üçü.**

**Discovery Potion — ERTELENDİ (kullanıcı kararı, 2026-07-22), MRNG-077'de ÇÖZÜLMEZ.** Ayrı bir
tasarım turu olmadan onaylanmaz; o tasarımın tanımlaması gereken unsurlar: (1) tam matematiksel
etki, (2) gösterilen-odds davranışı, (3) zone-özel havuzlarla etkileşim, (4) yinelenen/keşfedilmemiş
mutasyon davranışı, (5) pity etkileşimi, (6) ekonomi ve exploit riski. Zone-özel potion'lar da
AYNI şekilde 0.7 kapsamı dışında ERTELENDİ.

## 7. Simülasyon metodolojisi

MEVCUT `tools/economy_sim.luau` (MRNG-036) ALTYAPISI kullanılır — yeni bir simülasyon motoru
İCAT EDİLMEZ. Yeni senaryolar eklenir:

1. **1 saatlik oturum** (cooldown-bound maksimum roll oranı, MEVCUT Luck kalibrasyon senaryosuyla
   TUTARLI referans noktası).
2. **1 günlük oyuncu** (daily reward + tipik oturum sayısı).
3. **1 haftalık oyuncu** (zone unlock + ilk upgrade track'leri + potion kullanımı BİRLEŞİK).
4. **"En kötü senaryo" stres testi:** tüm çarpanlar (zone+potion+upgrade) AYNI ANDA maksimumdayken
   — bu senaryo `effectiveBonus`'un sert tavanının GERÇEKTEN tuttuğunu kanıtlar.

Her senaryonun çıktısı: efektif RNG dağılımı (gösterilen odds ile karşılaştırmalı), Shard
ekonomisi eğrisi (enflasyon kontrolü), zone-unlock süresi tahmini (sürtünme kontrolü).

## 8. Kabul kriteri (MRNG-077'nin kapanışı için)

- [ ] `effectiveBonus` formülü seçildi + katsayılar kalibre edildi (bu belgeye eklendi).
- [ ] Zone kilit eşiği (Ember Grove) TEK bileşenli, kesin sayı belirlendi.
- [x] Auto-Roll Eligibility / Zone Progression Support kararı verildi — **ERTELENDİ (0.8+)**.
- [ ] Kalan 3 track (Shard Gain, Potion Duration, Potion Strength) için GÜVENLİ/ERTELENDİ/YASAK
      kararı verildi.
- [x] Potion tipi kapsamı netleşti — **Luck/RollSpeed/ShardGain onaylı; Discovery Potion ve
      zone-özel potion'lar ERTELENDİ.**
- [ ] Onaylı 3 potion tipinin değer aralıkları kalibre edildi.
- [ ] "En kötü senaryo" stres testi PASS (enflasyon makul bantta).
- [ ] Kullanıcı balance-bandı ONAYI alındı.
