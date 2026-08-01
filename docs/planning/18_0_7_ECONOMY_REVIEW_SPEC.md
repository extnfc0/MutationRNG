# 18. 0.7 Economy Simulation and Balance Gate Spec (MRNG-077)

Statü: FORMÜL YAPISI + ADDITIVE-CAP TERCİHİ ONAYLANDI (kullanıcı kararı, 2026-08-01). **Aşağıdaki
somut sabitler (100 roll eşiği, `TOTAL_HARD_CAP=0.55`, `ZONE_CAP=0.12`/`ZONE_K=1.2`,
`POTION_BASE/CAP/K`, Shard Gain `cap=0.45`) GEÇİCİ olarak işaretlidir — MRNG-080'de gerçek
Studio/RNGEngine üzerinde motor-içi doğrulama yapılmadan KESİNLEŞMİŞ SAYILMAZ.** Bu belge hâlâ
`EconomyConfig.luau`'yu DEĞİŞTİRMEZ. Simülasyon RNGEngine/LuckMath/EconomyConfig formüllerinin
birebir mirror'ı ile (Node, deterministik/kapalı-form — RNG gerekmez, ağırlıklar kapalı-form
hesaplanabilir) çalıştırıldı; Roblox Studio bu oturumda bağlı DEĞİLDİ (`list_roblox_studios` →
inactive) — bu nedenle §9-13 **motor-dışı sayısal doğrulama** olarak işaretli. **MRNG-080'in
kabul kriterine bağlayıcı bir madde olarak eklendi: bu sabitler gerçek Studio/RNGEngine ile
yeniden hesaplanıp bu belgedeki Node-mirror sonuçlarıyla eşleştiği KANITLANMADAN
`EconomyConfig.luau`/yeni shared modüle YAZILAMAZ** (kanıt kuralı R-12 gereği, bu belge o farkı
gizlemez).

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

- [x] `effectiveBonus` formül YAPISI (logaritmik azalan-getiri + additive + hard-cap) ONAYLANDI
      (kullanıcı kararı, 2026-08-01) — **katsayılar GEÇİCİ**, MRNG-080'de motor-içi doğrulama
      bekliyor.
- [x] Zone kilit eşiği (Ember Grove) TEK bileşenli MODEL onaylandı; **100 sayısı GEÇİCİ**.
- [x] Auto-Roll Eligibility / Zone Progression Support kararı verildi — **ERTELENDİ (0.8+)**.
- [x] Kalan 3 track (Shard Gain, Potion Duration, Potion Strength) için GÜVENLİ/ERTELENDİ/YASAK
      kararı verildi (§5) — Shard Gain GÜVENLİ (additive+cap disiplinli), sayısal değerler GEÇİCİ.
- [x] Potion tipi kapsamı netleşti — **Luck/RollSpeed/ShardGain onaylı; Discovery Potion ve
      zone-özel potion'lar ERTELENDİ.**
- [x] Onaylı 3 potion tipinin değer aralıkları kalibre edildi — **GEÇİCİ**, MRNG-080/084'te
      motor-içi doğrulama bekliyor.
- [x] "En kötü senaryo" stres testi PASS (enflasyon makul bantta — bkz. §11).
- [x] TOTAL_HARD_CAP=0.55'e ulaşma süresi soruldu + kısmen cevaplandı (§13a, gerçek
      `EconomyConfig.luau` maliyet eğrisiyle) — potion-bağımlı kısım MRNG-084'ün Potion Strength
      maliyet eğrisini bekliyor.
- [x] Kullanıcı balance-bandı ONAYI alındı (2026-08-01, ŞARTLI — bkz. yukarıdaki GEÇİCİ
      işaretleri, kesinleşme MRNG-080 motor-içi doğrulamasına bağlı).

---

## 9. Simülasyon sonuçları — effectiveBonus formülü (ÖNERİ)

**Seçilen formül ailesi: logaritmik azalan-getiri, `term = cap * (1 - 1/(1 + k*x))`** (§2'nin
önerilen adayı) — hem zone hem potion terimi için, ayrı cap/k katsayılarıyla.

```
effectiveBonus(rank, luckLevel, zoneUnlockedCount, potionActive, potionStrengthLevel)
  = (rank - 1) * min(TOTAL_HARD_CAP,
      LUCK_BONUS_PER_LEVEL * luckLevel                      -- MEVCUT, değişmez (0.02/level)
      + zoneBonusTerm(zoneUnlockedCount)                    -- YENİ
      + potionBonusTerm(potionActive, potionStrengthLevel)  -- YENİ
    )
```

**Zone terimi (aday, GEÇİCİ — MRNG-080 motor-içi doğrulaması bekliyor):**
`zoneBonusTerm(n) = ZONE_CAP * (1 - 1/(1 + ZONE_K * n))`, `n` = açık zone sayısı (default hariç).
Aday katsayılar: `ZONE_CAP = 0.12`, `ZONE_K = 1.2`.

**Luck Potion terimi (aday, GEÇİCİ):** `potionBonusTerm = POTION_BASE + (POTION_CAP -
POTION_BASE) * (1 - 1/(1 + POTION_K * potionStrengthLevel))` — Potion Strength upgrade seviyesi
0 iken bile `POTION_BASE` uygulanır (potion'un kendisi bir taban etkiye sahip olmalı, yoksa
Potion Strength Lv.0'da potion "hissedilmez" olur). Aday katsayılar: `POTION_BASE = 0.04`,
`POTION_CAP = 0.10` (Potion Strength maxLevel=10'da ulaşılan tavan), `POTION_K = 0.35`.

**Hard cap (formül yapısı BAĞLAYICI — proposal §4; sayısal değer GEÇİCİ):**
`TOTAL_HARD_CAP = 0.55` — luck+zone+potion toplamı bu değeri AŞARSA kesilir (clamp), katsayılar
ne olursa olsun. Bu, gelecekte tek tek katsayılar ayarlansa bile toplam etkiyi sabit bir tavanda
tutan İKİNCİ bir güvenlik katmanı. **Additive+cap YAPISI onaylandı (kullanıcı kararı,
2026-08-01) — yalnız `0.55` sayısının kendisi MRNG-080'de motor-içi doğrulama bekliyor.**

## 10. Regresyon-sıfır ve mevcut-davranış doğrulaması

| Senaryo | COMMON | UNCOMMON | RARE | EPIC | LEGENDARY |
|---|---|---|---|---|---|
| luck=0, zone=0, potion=off (taban, 0.6 ile BİREBİR) | 60.000% | 28.000% | 9.000% | 2.500% | 0.500% (1 in 200) |
| luck=20 (mevcut max), zone=0, potion=off (0.6 mevcut davranışı — DEĞİŞMEDİ) | 49.100% | 32.079% | 13.257% | 4.501% | 1.064% (1 in 94) |

**Regresyon-sıfır garantisi PASS:** `luckLevel=0` durumu `RarityConfig.Tiers` taban ağırlıklarıyla
(60/28/9/2.5/0.5) ondalık noktasına kadar birebir eşleşiyor — zone/potion terimleri sıfırken
mevcut `LuckMath.computeForLevel` formülünden hiçbir sapma YOK (kod değişikliği luck-only yolu
etkilemiyor, yalnız yeni terimler EKLENİYOR).

## 11. Worst-case stres testi (luck=20 + zone=1 + Luck Potion maks + Potion Strength=10)

```
luckTerm=0.4000  zoneTerm=0.0655  potionTerm=0.0867  toplam(ham)=0.5521  clamp(cap=0.55)=0.5500
```

| Katman | Baseline (luck=0) | Worst-case (clamp'e çarpan) |
|---|---|---|
| LEGENDARY | 0.500% (1 in 200) | 1.226% (1 in 82) |
| EPIC | 2.500% (1 in 40) | 5.079% (1 in 20) |

**Sonuç: PASS.** Worst-case, taban orana göre Legendary'yi ~2.4x güçlendiriyor (1/200 → 1/82) —
bu, mevcut 0.6'nın luck=20-only worst-case'i (1/94) ile AYNI BÜYÜKLÜK MERTEBESİNDE (zone+potion
katkısı luck'ın kendisinden DAHA KÜÇÜK bir ek etki, hard cap sayesinde). Ezici/yıkıcı bir sıçrama
YOK — "gösterilen odds hâlâ anlamlı bir nadirlik hiyerarşisi ifade ediyor" ilkesi korunuyor.

**Zone teriminin azalan-getiri doğrulaması** (marjinal katkı gerçekten küçülüyor mu):

| Açık zone sayısı | zoneBonusTerm | Marjinal katkı |
|---|---|---|
| 1 (Ember Grove) | 0.0655 | 0.0655 |
| 2 | 0.0847 | 0.0193 |
| 3 | 0.0939 | 0.0092 |
| 4 | 0.0993 | 0.0054 |
| 5 | 0.1029 | 0.0035 |

Marjinal katkı her zone'da küçülüyor, `ZONE_CAP=0.12`'ye asimptotik olarak yaklaşıyor, hiç
AŞMIYOR — gerçek azalan-getiri doğrulandı (proposal §4'ün "azalan getiri VE sert tavan" ikili
gereksinimi karşılanıyor).

## 12. Shard Gain upgrade + Shard Gain Potion kombinasyonu (proposal'ın açıkça istediği stres testi)

**Aday değerler (GEÇİCİ — MRNG-080 motor-içi doğrulaması bekliyor):** Shard Gain upgrade
`baseCost=150, growth=1.28, maxLevel=15`, her seviye `+2%` (maxLevel'da toplam `+30%`); Shard
Gain Potion aktifken düz `+15%`. **Bağlayıcı kural (additive, çarpımsal DEĞİL — YAPI onaylı):**
`combinedBonus = min(SHARD_GAIN_HARD_CAP=0.45, upgradeBonus + potionBonus)` (`0.45` sayısının
kendisi GEÇİCİ, yapı BAĞLAYICI).

```
upgrade(max)=+30%  potion=+15%  ham toplam=+45%  clamp(cap=0.45)=+45%  (çarpan x1.45)
```

Naif çarpımsal birleşim `1.30 * 1.15 = x1.495` (+49.5%) olurdu — additive+cap disiplini bunu
`x1.45`'e (+45%) düşürüyor, proposal'ın "çarpanlar naif şekilde çarpılamaz" kısıtını somut
sayıyla doğruluyor.

**1 saatlik / 1 günlük (2 saat oturum) / 1 haftalık (14 saat toplam) oturum projeksiyonu**
(cooldown-bound, sürekli-durum yinelenen/salvage varsayımı — `tools/economy_sim.luau`'nun D9
"üst sınır senaryosu" disipliniyle TUTARLI, ROLL_COOLDOWN_SECONDS=2):

| Senaryo | 1 saat | 1 gün (2sa) | 1 hafta (14sa) | worst/new oranı |
|---|---|---|---|---|
| Yeni oyuncu (luck0, zone0) | 39,060 Shards | 78,120 Shards | 546,840 Shards | — |
| Orta-oyun (luck10, zone1, SG Lv.8) | 62,759 Shards | 125,518 Shards | 878,628 Shards | 1.61x |
| Worst-case (luck20, zone1, SG Lv.15 + potion) | 91,524 Shards | 183,048 Shards | 1,281,339 Shards | **2.34x** |

**Sonuç: PASS.** Worst-case/yeni-oyuncu oranı (2.34x) TÜM oturum uzunluklarında SABİT (çünkü
Shard-Gain bonusu roll-başı sabit bir çarpan, kendi kendini büyütmüyor — kazanılan Shards
DOĞRUDAN gelecek roll oranını ARTIRMIYOR, yalnız upgrade satın almayı hızlandırıyor, ki bu da
maxLevel=15'te DOYUYOR). Kendi-kendini-büyütme (runaway) riski simülasyonda GÖZLENMEDİ — hard
cap + additive disiplin bunu yapısal olarak engelliyor.

## 13. Ember Grove unlock eşiği (aday, tek bileşen: roll sayısı)

| Aday eşik | Cooldown-bound teorik minimum | Değerlendirme |
|---|---|---|
| 50 roll | 1.7 dk | Çok düşük — "unlock" hissi neredeyse anlamsız |
| **100 roll (ÖNERİLEN)** | **3.3 dk** | Gerçekçi oynanışta (hareket/UI/roll-dışı süre dahil) ~5-10 dk — düşük sürtünme hedefiyle uyumlu, ilk birkaç dakika içinde ulaşılabilir |
| 150 roll | 5.0 dk | Kabul edilebilir alternatif, biraz daha muhafazakâr |
| 250 roll | 8.3 dk | Çok yüksek — "düşük sürtünmeli erken ilerleme" (proposal §4) hedefini ihlal eder |

**ONAYLANDI (GEÇİCİ, kullanıcı kararı 2026-08-01): 100 roll, TEK bileşen** (roll sayısı) —
koleksiyon keşfi/Shards/Luck seviyesi gibi ek bileşenler EKLENMEZ (proposal'ın "aşırı bileşik
ilk-kilit YASAK" kısıtı). Sonraki zone'lar için eşik MRNG-083 sırasında (o zonun tasarımı
netleştiğinde) ayrıca kalibre edilir — proposal §4'ün "sonraki zone'lar önceki-zone-tamamlama
zorunlu bileşen" kuralı ile. **`100` sayısının kendisi MRNG-080'de motor-içi doğrulama
bekliyor** — yalnız TEK-bileşen (roll sayısı) modeli kesinleşmiş kabul edilir, sayı değil.

## 13a. TOTAL_HARD_CAP=0.55'e ulaşma süresi — gerçek EconomyConfig maliyet eğrisiyle (kullanıcı istekli ek)

**Kaynak:** `src/ReplicatedStorage/Shared/EconomyConfig.luau` (Node mirror DEĞİL, gerçek repo
dosyası okundu) — `Luck = { baseCost = 100, growth = 1.30, maxLevel = 20 }`,
`cost(level) = floor(baseCost * growth^level)`.

**Luck'ı 20. seviyeye maksimize etmenin kümülatif maliyeti** (level 0→20, 20 satın alma):

| Seviye aralığı | Maliyet | Kümülatif |
|---|---|---|
| 0→1 | 100 | 100 |
| 5→6 | 371 | 1,274 |
| 10→11 | 1,378 | 5,636 |
| 15→16 | 5,118 | 21,840 |
| 19→20 | 14,619 | **63,008** |

**Toplam: 63,008 Shards** Luck'ı maksimize etmek için gerekli.

**Süre tahmini** (§7/§12'nin kendi "yeni oyuncu" kazanç oranı — 39,060 Shards/saat,
cooldown-bound sürekli-durum varsayımı, AYNI muhafazakâr-olmayan üst-sınır disipliniyle):

```
63,008 Shards ÷ 39,060 Shards/saat ≈ 1.61 saat  (Luck Lv.20'ye, yalnız-luck senaryosu)
```

Bu, `EconomyConfig.luau`'nun kendi yorum satırındaki ("Luck BİLEREK 1 saatlik üst-sınır
senaryosunda bile maxLevel'a ulaşmaz") disiplinle KABA olarak tutarlı — idealize edilmiş
cooldown-bound model bile Luck'ı maksimize etmek için 1 saatin biraz ÜZERİNDE gerektiriyor;
gerçekçi (roll-dışı UI/hareket zamanı dahil) oynanışta bu süre GÖZLE GÖRÜLÜR biçimde daha uzun
olur (§7/§12 disipliniyle tutarlı bir üst-sınır/muhafazakâr-olmayan tahmin, gerçek sayı MRNG-080
öncesi `tools/economy_sim.luau` ile doğrulanmalı).

**Ember Grove zone-unlock süresi** (100 roll, §13) bu sürenin yanında İHMAL EDİLEBİLİR
büyüklükte (~3.3-10 dakika vs ~1.6 saat) — oyuncu Luck'ı maksimize etmeden ÇOK ÖNCE Ember
Grove'u açar.

**ÖNEMLİ SINIR — `TOTAL_HARD_CAP=0.55`'in KENDİSİ yalnız-Luck+zone ile ULAŞILAMAZ:**
`luckTerm(20) + zoneTerm(1) = 0.4000 + 0.0655 = 0.4655` (§11) — cap'in `%85`'i, potion OLMADAN.
Cap'e (`0.55`) fiilen dokunmak için EK OLARAK `potionTerm ≥ 0.0845` gerekir, bu da yaklaşık
`potionStrengthLevel ≥ 9` (§9 formülüyle, `POTION_K=0.35`) VE o anda AKTİF bir Luck Potion
gerektirir — yani cap yalnız "Luck maksimize + Ember Grove açık + güçlü bir Luck Potion aktifken"
ULAŞILAN GEÇİCİ bir tavan, sürekli/dinlenme-durumu bir seviye DEĞİL.

**Hesaplanamayan kısım (AÇIK BAĞIMLILIK):** Potion Strength upgrade'inin kendi maliyet eğrisi
(`baseCost`/`growth`/`maxLevel`) henüz `EconomyConfig.luau`'da YOK — MRNG-084'ün tasarlayacağı
bir track (§5). Bu yüzden "cap'e TAM olarak kaç saatte ulaşılır" sorusunun potion-bağımlı kısmı
MRNG-084'ün Potion Strength maliyet eğrisi belirlenmeden KESİN sayıyla cevaplanamaz — yalnız
yukarıdaki yalnız-Luck+zone bileşeni (≈1.6 saat, cap'in %85'i) gerçek kaynaktan hesaplanabildi.
MRNG-084 sırasında bu bölüm güncellenmelidir.

## 14. Reddedilen alternatifler

- **Sert-tavanlı doğrusal (`min(k*level, cap)`)** zone/potion terimi için: basit ama "azalan
  getiri" garantisi vermiyor (yalnız ani bir kesme noktası) — proposal'ın ikili gereksinimini
  (azalan-getiri VE sert-tavan) TEK formülle karşılamıyor, REDDEDİLDİ.
- **Çarpımsal birleşim** (luck × zone × potion × upgrade): proposal §4'ün açık yasağı —
  değerlendirilmedi.
- **250+ roll Ember Grove eşiği:** düşük-sürtünme hedefini ihlal ettiği için REDDEDİLDİ.
- **Shard Gain upgrade maxLevel'ı luck ile aynı (20)**: simülasyon 15'in yeterli derinlik
  sağladığını ve daha erken doygunlaşmanın kendi-kendini-büyütme riskini daha güvenli tuttuğunu
  gösterdi — 20 REDDEDİLDİ (gerekçesiz risk artışı).

## 15. Varsayımlar (açıkça belirtiliyor)

- Simülasyon "sürekli-durum yinelenen/salvage" varsayımı kullanıyor (her roll bir duplicate gibi
  ele alınıyor, `tools/economy_sim.luau`'nun D9 AutoShards varsayımıyla TUTARLI) — gerçek
  oyuncular envanter biriktirir, bu yüzden gerçek Shard kazancı bu sayılardan DAHA DÜŞÜK olur
  (bu simülasyon üst-sınır/muhafazakâr-olmayan bir tahmindir, MRNG-080 öncesi gerçek
  `tools/economy_sim.luau` çalıştırması bunu doğrulamalı).
- "1 gün" = 2 saatlik tek oturum, "1 hafta" = 14 saatlik toplam oynanış varsayıyor (gerçek
  oyuncu davranışı verisi YOK — playtest verisi geldiğinde kalibre edilir, EconomyConfig.luau
  yorumundaki mevcut disiplinle TUTARLI).
- Potion aktivasyon oranı (ne sıklıkla aktif) bu simülasyonda "her zaman aktif" varsayıldı
  (worst-case için kasıtlı — gerçek ortalama kullanım DAHA DÜŞÜK olur).
