# 19. 0.7 Profile Schema Migration Spec (MRNG-078) — dosya adı "V5", gerçek sürüm v2→v3

Statü: PLANLAMA. **Dosya adı kullanıcının istediği "V5_SPEC" olarak bırakıldı** (deliverable
adı sabit tutuldu) ama içerik repo-doğrulanan gerçek sürüm numarasını kullanır: bugünkü
`Migrations.CURRENT_VERSION = 2` (`Migrations.luau:15`), bu yüzden 0.7'nin gerçek migration'ı
**v2→v3**'tür, "v4→v5" değil. Bu, `docs/planning/16_0_7_PROGRESSION_EXPANSION_PROPOSAL.md`'nin
kendisinin daha önce yaptığı "v3→v4 varsayımı → v1→v2 düzeltmesi" ile AYNI disiplin (CLAUDE.md
çelişki önceliği: repo-doğrulanan gerçek durum, plan varsayımının ÜSTÜNDEDİR). Bu belge hiçbir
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
-- MRNG-085. Key = potion tipi id (ör. "POTION_LUCK", "POTION_ROLLSPEED", "POTION_SHARDGAIN",
-- "POTION_DISCOVERY" — kesin ID listesi MRNG-077/079'da netleşir, MutationCatalog'un MUT_*
-- deseniyle TUTARLI bir isimlendirme kullanılmalı). Value = sahip olunan, henüz aktifleştirilmemiş
-- adet.

activePotions: { [string]: { expiresAt: number, potionType: string } },
-- MRNG-086. Key = benzersiz aktivasyon ID'si (birden fazla FARKLI tip eşzamanlı aktif olabildiği
-- için tek bir "activePotion: {...}?" alanı YETERSİZ — proposal §8: "farklı tipler eşzamanlı
-- aktif olabilir"). expiresAt SUNUCU-ÜRETİMLİ os.time() + duration; offline'da DURMAZ (client
-- kapalıyken de zaman ilerler, rejoin'de expiresAt ile karşılaştırılır — YENİ bir "duraklama"
-- mantığı İCAT EDİLMEZ).
```

**Ayrı idempotency alanı (proposal §8 bağlayıcı düzeltmesi — `receipts` YALNIZ Developer Product):**

```lua
potionGrantLog: { [string]: { grantedAt: number } },
-- MRNG-085. `receipts` ile AYNI ŞEKİL ama TAMAMEN AYRI alan/namespace — ProcessReceipt'in
-- dokunmadığı bir yer. Key formatı kaynağa göre değişir (ör. "daily:{utcDay}",
-- "objective:{objectiveId}") — MonetizationService.luau'nun "check-önce → enqueue-içinde-kaydet
-- → check-sonra" deseniyle AYNI (satır 70-106), farklı tablo üzerinde.
```

## 3. Açık soru — Upgrade track'lerin yerleşimi (MRNG-078'in çözeceği)

`progression: { luckLevel, rollSpeedLevel, storageLevel }` sabit-alanlı bir tablo — yeni bir
Upgrade track eklemek (`ProgressionService.LEVEL_FIELD_BY_UPGRADE` deseni) bu tabloya YENİ bir
sabit alan eklemek anlamına gelir (ör. `shardGainLevel: number`). İki seçenek:

- **Seçenek A — sabit alan ekleme (mevcut desenle TUTARLI):** her yeni track `progression`'a
  yeni bir `xLevel: number` alanı olarak eklenir. Basit, `ProgressionService`'in mevcut
  `LEVEL_FIELD_BY_UPGRADE` tablosu deseniyle DOĞRUDAN uyumlu. **Önerilen** — mevcut kodun
  minimum değişikliğini gerektirir.
- **Seçenek B — genel `{ [upgradeId]: number }` sözlüğe geçiş:** daha esnek (gelecekte track
  eklemek migration gerektirmez) ama `progression`'ın MEVCUT sabit-alan şeklini DEĞİŞTİRİR
  (yapısal migration, v2 profillerin `luckLevel`/`rollSpeedLevel`/`storageLevel`'inin yeni
  sözlüğe TAŞINMASI gerekir — daha riskli, daha büyük migration yüzeyi).

**MRNG-078 kararı gerekiyor.** Bu spec'in önerisi: **Seçenek A** — proposal §10'un "kapsam
genişlemesi YÜKSEK risk" uyarısına uygun, minimum-yüzey değişiklik. Seçenek B yalnız MRNG-077
ÇOK SAYIDA gelecek track öngörüyorsa (0.8+) gerekçelendirilip 0.8'e ERTELENİR.

## 4. Migration adımı taslağı (MRNG-080'de gerçek koda dönüşür)

```lua
-- Migrations.luau steps[2] TASLAK (kod DEĞİL, spec):
[2] = function(data: any): any
    data.schemaVersion = 3
    data.unlockedZones = data.unlockedZones or {}
    data.potionInventory = data.potionInventory or {}
    data.activePotions = data.activePotions or {}
    data.potionGrantLog = data.potionGrantLog or {}
    -- Seçenek A ise: data.progression.shardGainLevel = data.progression.shardGainLevel or 0 (vb.)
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
6. **Rollback dokümantasyonu** — `Migrations.CURRENT_VERSION` 3'ten 2'ye geri alınırsa: yeni
   alanlar (`unlockedZones` vb.) DataStore'da KALIR ama v2 kodu bunları hiç OKUMAZ/YAZMAZ
   (zararsız fazlalık alan) — `DataService`'in `schemaVersion > CURRENT_VERSION` karantina
   mantığı (`DataService.luau:147-150`) burada DEVREYE GİRMEZ çünkü rollback sonrası
   `schemaVersion` alanının KENDİSİ de 2'ye döndürülmüş olur (rollback prosedürü bunu netleştirir
   — DataStore'daki `schemaVersion=3` profillerin rollback sonrası nasıl ele alınacağı MRNG-080'de
   AÇIKÇA yazılmalı, bu ayrıntı burada bilinçli olarak boş bırakıldı çünkü kesin rollback
   prosedürü implementasyon sırasında netleşir).

## 6. Kapsam dışı (bu spec'te YOK)

- Gerçek DataStore'a yazım (CLAUDE.md: "test amaçlı bile gerçek DataStore'a plan dışı veri
  yazılmaz" — tüm testler Studio mock profil ile).
- `receipts` alanının YAPISININ değişmesi (ProcessReceipt'e ÖZEL kalır).
- Zone-luck RNG formülü (bkz. `18_0_7_ECONOMY_REVIEW_SPEC.md`).

## 7. Kabul kriteri (MRNG-078'in kapanışı için)

- [ ] Seçenek A/B kararı verildi (bu spec Seçenek A'yı önerir).
- [ ] Potion tipi ID listesi netleşti (MRNG-077/079 ile koordineli).
- [ ] `activePotions` anahtar stratejisi (benzersiz aktivasyon ID formatı) netleşti.
- [ ] `potionGrantLog` anahtar formatı (kaynak-başına) netleşti.
- [ ] Migration adımı taslağı (§4) kod-yazılmaya HAZIR.
- [ ] Rollback prosedürü (§5.6) implementasyon öncesi TAM netleşti.
- [ ] Kullanıcı şema onayı alındı.
