# 19. 0.7 Profile Schema Migration Spec (MRNG-078) — Schema v2→v3

Statü: KULLANICI ONAYI ALINDI (2026-08-01, şartlı — bkz. §5.6 downgrade-alan-koruma ŞARTI +
§5 madde 7 yeni fixture senaryosu). **Düzeltme (2026-07-22, kullanıcı kararı):** dosya v5/v4 varsayımıyla
oluşturulmuştu; bu oturumda repo kanıtıyla (`Migrations.CURRENT_VERSION = 2`,
`Migrations.luau:15`, ve `f8c9ba8` dışında bu dosyaya dokunan başka commit YOK — git log ile
doğrulandı) yeniden teyit edilip `19_0_7_SCHEMA_V5_SPEC.md`'den `19_0_7_SCHEMA_V3_SPEC.md`'ye
git-farkındalıklı taşındı. 0.7'nin gerçek migration'ı **v2→v3**'tür, "v3→v4" veya "v4→v5" değil.
Bu, `docs/planning/16_0_7_PROGRESSION_EXPANSION_PROPOSAL.md`'nin kendisinin daha önce yaptığı
"v3→v4 varsayımı → v1→v2 düzeltmesi" ile AYNI disiplin (CLAUDE.md çelişki önceliği:
repo-doğrulanan gerçek durum, plan varsayımının ÜSTÜNDEDİR). Bu belge hiçbir
`Types.luau`/`Migrations.luau` DEĞİŞİKLİĞİ YAPMAZ — yalnız spec.

## 1. Mevcut şema durumu (doğrulanmış, `Types.luau` + `Migrations.luau`)

```
schemaVersion = 2 (CURRENT_VERSION)
inventory: { string }
createdAt: number
equipped: { [string]: string }
shards: number
progression: { luckLevel, rollSpeedLevel, storageLevel: number }
collectionDiscovered: { [string]: boolean }
daily: { objectiveType, progress, target, rewardShards, rewardClaimed, utcDay }
pity: { rollsSinceRare: number }
receipts: { [string]: { grantedAt: number } }
```

**Önemli ayrım (repo'da doğrulandı):** `equipped`/`shards`/`daily` gibi alanlar hiçbir zaman
gerçek migration TETİKLEMEDİ — ProfileStore `Reconcile()` ile additive olarak dolduruldu. Yalnız
`pity`+`receipts` GERÇEK v1→v2 migration adımını (steps[1]) gerektirdi, çünkü kullanıcı "additive-
Reconcile kısayolu kullanılmasın, gerçek migration egzersizi yapılsın" talimatı verdi (bkz.
`Migrations.luau:50-53` yorumu). **0.7 alanları için AYNI disiplin izlenir** — teknik olarak
Reconcile ile de doldurulabilecekleri halde, proje precedent'ı gereği gerçek `schemaVersion`
artışı + açık migration adımı kullanılır.

## 2. Önerilen v3 alan eklemeleri (proposal §8a'dan, EN AZ bu üçü)

```lua
-- YENİ, PlayerProfileData'ya eklenecek (MRNG-080'de gerçek kod):

unlockedZones: { [string]: boolean },
-- MRNG-081. Key = ZoneConfig zone id ("ember_grove", gelecek zone'lar). "default" (Ana Kavşak)
-- bu tabloda GÖRÜNMEZ — her zaman erişilebilir, ayrı bir unlock kaydı gerektirmez (proposal §4:
-- Ana Kavşak her zaman açık). Kalıcı — bir kez true olan asla false'a dönmez (MRNG-081 kabul
-- kriteri).

potionInventory: { [string]: number },
-- MRNG-085. Key = potion tipi id. **Onaylı 0.7 ilk-tur ID listesi (kullanıcı kararı,
-- 2026-07-22): "POTION_LUCK", "POTION_ROLLSPEED", "POTION_SHARDGAIN" — YALNIZ bu üçü.**
-- "POTION_DISCOVERY" ve zone-özel potion ID'leri 0.7 KAPSAMI DIŞINDA ERTELENDİ (Discovery Potion
-- ayrı bir tasarımı gerektirir — bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md` §6). Kesin isimlendirme
-- MutationCatalog'un MUT_* deseniyle TUTARLI olmalı. Value = sahip olunan, henüz
-- aktifleştirilmemiş adet.

activePotions: { [string]: { expiresAt: number, potionType: string } },
-- MRNG-086. Key = benzersiz aktivasyon ID'si (birden fazla FARKLI tip eşzamanlı aktif olabildiği
-- için tek bir "activePotion: {...}?" alanı YETERSİZ — proposal §8: "farklı tipler eşzamanlı
-- aktif olabilir"). expiresAt SUNUCU-ÜRETİMLİ os.time() + duration; offline'da DURMAZ (client
-- kapalıyken de zaman ilerler, rejoin'de expiresAt ile karşılaştırılır — YENİ bir "duraklama"
-- mantığı İCAT EDİLMEZ).
--
-- **Anahtar formatı KARAR VERİLDİ (MRNG-078):** `{potionType}:{activationSeq}` — ör.
-- "POTION_LUCK:1". `activationSeq`, o potion tipi için bu profildeki artan bir sayaçtır (aynı
-- tipin süre-uzatma senaryosunda AYNI anahtar güncellenir — proposal §8: "aynı tip süre uzatır,
-- yeni bir aktivasyon KAYDI YARATMAZ"; farklı TİP her zaman farklı anahtar alır çünkü
-- `potionType` anahtarın parçası). Bu, `DataService.enqueue` seri-kuyruk deseninde race
-- koşulunu ANAHTAR ÇAKIŞMASI riski OLMADAN çözer (aynı tip aktivasyonu her zaman AYNI anahtara
-- yazar, farklı tip her zaman yeni bir anahtar açar — os.time() bazlı anahtar yerine tercih
-- edildi çünkü aynı saniyede iki aktivasyon os.time() çakışması yaratabilirdi).
```

**Ayrı idempotency alanı (proposal §8 bağlayıcı düzeltmesi — `receipts` YALNIZ Developer Product):**

```lua
potionGrantLog: { [string]: { grantedAt: number } },
-- MRNG-085. `receipts` ile AYNI ŞEKİL ama TAMAMEN AYRI alan/namespace — ProcessReceipt'in
-- dokunmadığı bir yer. Key formatı kaynağa göre değişir (ör. "daily:{utcDay}",
-- "objective:{objectiveId}") — MonetizationService.luau'nun "check-önce → enqueue-içinde-kaydet
-- → check-sonra" deseniyle AYNI (satır 70-106), farklı tablo üzerinde.
```

## 3. Upgrade track'lerin yerleşimi — KARAR VERİLDİ (kullanıcı onayı, 2026-07-22)

`progression: { luckLevel, rollSpeedLevel, storageLevel }` sabit-alanlı bir tablo — yeni bir
Upgrade track eklemek (`ProgressionService.LEVEL_FIELD_BY_UPGRADE` deseni) bu tabloya YENİ bir
sabit alan eklemek anlamına gelir. İki seçenek değerlendirildi:

- **Seçenek A — sabit alan ekleme (mevcut desenle TUTARLI):** her yeni track `progression`'a
  yeni bir `xLevel: number` alanı olarak eklenir. Basit, `ProgressionService`'in mevcut
  `LEVEL_FIELD_BY_UPGRADE` tablosu deseniyle DOĞRUDAN uyumlu, mevcut kodun minimum değişikliğini
  gerektirir.
- **Seçenek B — genel `{ [upgradeId]: number }` sözlüğe geçiş:** `progression`'ın MEVCUT
  sabit-alan şeklini DEĞİŞTİRİR (yapısal migration, daha riskli, daha büyük migration yüzeyi).

**ONAYLANDI: Seçenek A (flat-field).** Yeni alanlar MEVCUT `progression` yapısı ALTINDA kalır:
`shardGainLevel`, `potionDurationLevel`, `potionStrengthLevel`. Seçenek B (genel upgrade
sözlüğüne geçiş) 0.7 kapsamı DIŞINDA — geniş bir progression-şema refactor'u bu sürümde
YAPILMAZ.

## 4. Migration adımı taslağı (MRNG-080'de gerçek koda dönüşür)

```lua
-- Migrations.luau steps[2] TASLAK (kod DEĞİL, spec):
[2] = function(data: any): any
    data.schemaVersion = 3
    data.unlockedZones = data.unlockedZones or {}
    data.potionInventory = data.potionInventory or {}
    data.activePotions = data.activePotions or {}
    data.potionGrantLog = data.potionGrantLog or {}
    -- Seçenek A (ONAYLANDI): mevcut progression tablosuna flat-field ekleme
    data.progression = data.progression or {}
    data.progression.shardGainLevel = data.progression.shardGainLevel or 0
    data.progression.potionDurationLevel = data.progression.potionDurationLevel or 0
    data.progression.potionStrengthLevel = data.progression.potionStrengthLevel or 0
    return data
end
```

`Migrations.getDefaultProfile()` de AYNI yeni alanlarla güncellenir (yeni oyuncu şablonu).

## 5. Zorunlu migration kanıtı (proposal §8a + CLAUDE.md güvenlik istisnası — kısayol YOK)

MRNG-080'in kabul kriteri, HEPSİ otomatik fixture test olarak:

1. **Gerçekçi v2→v3 fixture** — dolu envanter/koleksiyon/pity/receipts içeren gerçek bir v2
   profili migrate edilir, TÜM eski veri KORUNUR + yeni alanlar boş-ama-doğru-şekilli eklenir.
2. **Zaten-v3 profil** — migration no-op olarak geçer (idempotent giriş kontrolü).
3. **İdempotent ikinci çalıştırma** — AYNI profile migration İKİ KEZ uygulanır, sonuç birinci
   çalıştırmayla BİREBİR aynı (veri kaybı/çoğaltma yok).
4. **Bozuk/eksik opsiyonel alan** — ör. `unlockedZones=nil` veya `activePotions={}` yerine
   `activePotions=nil` gelen bozuk veri güvenli şekilde ele alınır (crash YOK, `or {}` fallback'i
   çalışır).
5. **Tam koruma doğrulaması** — inventory, collectionDiscovered, shards, progression (mevcut 3
   track), pity, daily, receipts, createdAt migration SONRASI migration ÖNCESİYLE BİREBİR
   (yeni alanlar hariç) eşleşir.
6. **Rollback dokümantasyonu — FİNALİZE (MRNG-078):** `Migrations.CURRENT_VERSION` kod içinde
   3'ten 2'ye geri alınırsa (acil rollback senaryosu, ör. MRNG-080 sonrası kritik bir bug):
   - Kod DEĞİŞMEZ öncesi zaten `schemaVersion=3` yazılmış DataStore profilleri OLDUĞU GİBİ kalır
     — geriye dönük bir "downgrade migration" adımı YAZILMAZ (tek yönlü migration disiplini,
     `Migrations.migrate`'in mevcut "yalnız YUKARI doğru" yorumuyla TUTARLI, satır 69-70).
   - v2 koduna dönüldüğünde bu profiller `Migrations.migrate` çağrılmadan DOĞRUDAN okunur (zaten
     `schemaVersion >= CURRENT_VERSION` ise migration döngüsü hiç çalışmaz) — `unlockedZones`/
     `potionInventory`/`activePotions`/`potionGrantLog`/yeni `progression` alanları v2 kodu
     tarafından hiç OKUNMAZ/YAZILMAZ (zararsız fazlalık veri, `DataService`'in mevcut
     `schemaVersion > CURRENT_VERSION` karantina mantığı — `DataService.luau:147-150` —
     BURADA DEVREYE GİRMEZ çünkü `3 > 2` durumu tam olarak bu karantina koşulunu TETİKLER: v2
     koduna rollback sonrası `schemaVersion=3` profiller "gelecek sürüm verisi" olarak
     ALGILANIR ve read-only karantinaya girer).
   - **Bu nedenle gerçek rollback prosedürü İKİ seçenek sunar (MRNG-080'de kod-seviyesinde
     kesinleşir, burada karar iskeleti):** (a) rollback SIRASINDA `Migrations.CURRENT_VERSION`'ı
     2'ye düşürmenin YANI SIRA bir tek-seferlik "downgrade quarantine bypass" script'i ile
     etkilenen profillerin `schemaVersion`'ını da 2'ye YAZMAK (yeni alanlar DataStore'da kalır
     ama v2 kodu onları okumaz — zararsız), (b) rollback'i schemaVersion alanına DOKUNMADAN
     yapmak ve TÜM v3 profillerin geçici olarak read-only karantinaya girmesini KABUL etmek
     (daha güvenli ama oyuncu-etkisi daha yüksek). **ONAYLANDI: (a)** (kullanıcı kararı,
     2026-08-01) — DataService'in mevcut quarantine mekanizması zaten "salt-okunur mod, profil
     asla boş veriyle ezilmez" ilkesini koruyor, (a) bu ilkeyi ihlal etmeden oyuncu kesintisini
     en aza indiriyor.
   - **BAĞLAYICI ŞART (kullanıcı kararı, 2026-08-01):** (a)'nın "downgrade quarantine bypass"
     script'i `schemaVersion`'ı 3'ten 2'ye yazarken 4 yeni alanı (`unlockedZones`,
     `potionInventory`, `activePotions`, `potionGrantLog`) **SİLMEZ** — bu alanlar profilde
     OLDUĞU GİBİ kalır, yalnız v2 koduna göre GÖZ ARDI EDİLİR (v2 kodu onları hiç okumaz/yazmaz).
     Script bu 4 alanı temizleyen/silen bir adım İÇEREMEZ; tek yaptığı `schemaVersion` alanının
     kendisini değiştirmektir. Bu, ileride tekrar v3'e YÜKSELTİLİRSE (roll-forward) oyuncunun
     `unlockedZones`/`potionInventory`/`activePotions` ilerlemesinin KAYBOLMAMASINI garanti eder
     — downgrade+upgrade döngüsü veri kaybına yol AÇMAMALIDIR (R-12 kanıt kuralı, MRNG-080
     fixture testiyle kanıtlanır, bkz. §5 madde 7 aşağıda).
7. **YENİ — downgrade→upgrade roll-forward fixture (kullanıcı ŞARTI, 2026-08-01):** dolu
   `unlockedZones`/`potionInventory`/`activePotions` içeren gerçek bir v3 profili alınır →
   §5.6(a) downgrade-bypass script'i uygulanır (`schemaVersion` 3→2, 4 yeni alan SİLİNMEDEN
   kalır) → AYNI profile migration TEKRAR uygulanır (`schemaVersion` 2→3, steps[2] yeniden
   çalışır) → sonuçta `unlockedZones`/`potionInventory`/`activePotions` içeriği downgrade
   ÖNCESİYLE BİREBİR aynı olmalı (`data.unlockedZones = data.unlockedZones or {}` deseni zaten
   var olan dolu tabloyu EZMEZ, yalnız `nil` ise boş tablo atar — bu davranış bu fixture'la
   açıkça kanıtlanır). PASS kriteri: veri kaybı YOK, çoğaltma YOK.

## 6. Kapsam dışı (bu spec'te YOK)

- Gerçek DataStore'a yazım (CLAUDE.md: "test amaçlı bile gerçek DataStore'a plan dışı veri
  yazılmaz" — tüm testler Studio mock profil ile).
- `receipts` alanının YAPISININ değişmesi (ProcessReceipt'e ÖZEL kalır).
- Zone-luck RNG formülü (bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md`).

## 7. Kabul kriteri (MRNG-078'in kapanışı için)

- [x] Seçenek A/B kararı verildi — **Seçenek A (flat-field), kullanıcı onayı 2026-07-22**.
- [x] Potion tipi ID listesi netleşti — **POTION_LUCK / POTION_ROLLSPEED / POTION_SHARDGAIN
      (yalnız bu üçü, ilk tur onaylı). Discovery Potion ve zone-özel potion'lar ERTELENDİ.**
- [x] `activePotions` anahtar stratejisi netleşti — **`{potionType}:{activationSeq}`** (§2).
- [x] `potionGrantLog` anahtar formatı netleşti — **kaynağa göre, ör. `daily:{utcDay}`,
      `objective:{objectiveId}`** (§2).
- [x] Migration adımı taslağı (§4) kod-yazılmaya HAZIR.
- [x] Rollback prosedürü (§5.6) finalize — **Seçenek (a) ONAYLANDI: downgrade sırasında
      etkilenen profillerin `schemaVersion`'ı da 2'ye yazılır**, karantina tetiklenmez. **ŞART:
      4 yeni alan downgrade sırasında SİLİNMEZ, yalnız v2 kodu tarafından göz ardı edilir.**
- [x] Downgrade→upgrade roll-forward fixture senaryosu eklendi (§5 madde 7) — MRNG-080'in
      otomatik test paketine dahil edilecek.
- [x] Kullanıcı şema onayı alındı (2026-08-01, yukarıdaki ŞARTLA — bkz. commit).
