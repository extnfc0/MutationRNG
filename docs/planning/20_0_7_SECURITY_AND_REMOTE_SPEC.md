# 20. 0.7 Security, Remote, Validator, and Threat-Model Spec (MRNG-079)

Statü: KULLANICI ONAYI ALINDI (2026-08-01, şartlı — PotionActivate rate limit 5/10sn→2/10sn
DEĞİŞTİRİLDİ + ZoneUnlockClaimRequest/PotionActivateRequest idempotency ŞARTI eklendi, bkz. §2).
CLAUDE.md kuralı: "yeni remote = threat model satırı + Validators
şeması + fuzz testi, üçü olmadan merge edilmez." Bu belge her üçünü TASLAK olarak sağlar; gerçek
kod MRNG-080+'de yazılır. Mevcut threat-model numaralandırması `docs/planning/
04_SECURITY_THREAT_MODEL.md`'de T-01'den T-23'e kadar dolu (repo'da doğrulandı) — 0.7 yeni
tehditleri **T-24'ten başlar**. Potion tipi kapsamı `19_0_7_SCHEMA_V3_SPEC.md`/
`18_0_7_ECONOMY_REVIEW_SPEC.md` ile TUTARLI: yalnız `POTION_LUCK`/`POTION_ROLLSPEED`/
`POTION_SHARDGAIN` (Discovery Potion ve zone-özel potion'lar 0.7 kapsamı dışı — bu belgedeki
remote/Validator tasarımları bu üç tipi kapsayacak şekilde YETERLİ, dördüncü bir tip
eklenmeden).

## 1. Mevcut remote/Validator deseni (korunacak disiplin)

`Validators.luau` her remote için: (a) argüman sayısı/tip kontrolü, (b) `MAX_STRING_ARG_LENGTH=64`
sınırı, (c) yorum satırında hangi threat-model ID'sinin kapsandığı. Sahiplik/bakiye/idempotency
kontrolü Validators'ın DIŞINDA, ilgili Service'te (ör. `EconomyService`, `ProgressionService`)
yapılır — Validators yalnız **payload ŞEKLİ**. 0.7 remote'ları AYNI ikili ayrımı izler.

## 2. Yeni remote'lar (taslak — kesin isim/şekil MRNG-080+'de netleşir)

### ZoneUnlockStatusRequest (RemoteFunction, mevcut `GetProfileState` desenine dahil edilebilir)

- **Amaç:** Client'ın `unlockedZones` + mevcut zone-kilit ilerleme durumunu okuması.
- **KARAR VERİLDİ: yeni remote AÇILMAZ.** `unlockedZones`, MEVCUT `GetProfileState` payload'ına
  eklenir (proposal'ın "yeni remote EKLEMEDEN mevcut sözleşmeyi genişlet" tercihi — StateSync/
  GetProfileState zaten TÜM profil özetini taşıyan genel-amaçlı remote'lar, ek alan YENİ bir
  saldırı yüzeyi AÇMAZ).
- **Threat model (T-24 aday):** Veri ifşası sınıfı (T-20 ile AYNI aile) — `unlockedZones` yalnız
  KENDİ oyuncunun verisi, başka oyuncunun zone durumu asla dönmez (InspectRequest'in whitelist
  deseniyle TUTARLI, ama zone bilgisi InspectRequest yanıtına DAHİL EDİLMEZ — proposal kapsamı
  dışı).
- **Validator:** Mevcut `GetProfileState`'in parametresiz şekli DEĞİŞMEZ (yeni argüman yok).

### ZoneUnlockClaimRequest (RemoteEvent + Result)

- **Amaç:** Oyuncu eşiğe ulaştığında zone'u KALICI olarak açar (mevcut
  `ClaimDailyRewardRequest`'in parametresiz-niyet desenine YAKIN, ama zoneId parametresi gerekir
  çünkü birden fazla zone olabilir).
- **Args:** `zoneId: string`.
- **Threat model (T-25 aday):** Çift-unlock / sahte-eşik iddiası — client `zoneId` gönderir ama
  eşik karşılanıp karşılanmadığı TAMAMEN server-side `ZoneProgressionService`'te (gerçek
  roll/discover sayaçlarından) hesaplanır, client'ın "eşiğe ulaştım" iddiası asla GÜVENİLMEZ
  (D6 ile TUTARLI). Zaten-açık bir zone'a tekrar claim isteği ZARARSIZ no-op döner (idempotent —
  `unlockedZones[zoneId]` zaten true ise erken çıkış). **İdempotency ŞARTI ONAYLANDI (kullanıcı
  kararı, 2026-08-01):** bu davranış zaten MonetizationService'in "check-önce → işle → check
  gerekmez çünkü hedef durum (`true`) tekrar yazılsa da zararsız" desenine denk düşüyor — AYNI
  isteğin ağ-tekrarında (retry) veya kullanıcının art arda tıklamasında `unlockedZones[zoneId]`
  İKİ KEZ `true`'ya YAZILMAZ/ikinci bir yan etki (ör. ikinci bir unlock-bildirimi) TETİKLENMEZ —
  MRNG-081'in kabul kriterine bu açık ifadeyle eklenir.
- **Rate limit — FİNALİZE:** `ZONE_UNLOCK_CLAIM_REQUESTS_PER_WINDOW = 3`,
  `ZONE_UNLOCK_CLAIM_WINDOW_SECONDS = 10` (nadir bir eylem, düşük limit yeterli — spam'in
  TEK gerçek riski gereksiz sunucu yükü, exploit riski YOK çünkü zaten-açık zone idempotent
  no-op döner).
- **Validator taslağı:**
  ```lua
  function Validators.validateZoneUnlockClaimRequest(args: { any }): ValidationResult
      if #args ~= 1 or type(args[1]) ~= "string" then
          return fail("ZoneUnlockClaimRequest: tek argüman (zoneId: string) gerekli")
      end
      if #(args[1] :: string) > MAX_STRING_ARG_LENGTH then
          return fail("ZoneUnlockClaimRequest: zoneId çok uzun")
      end
      return ok()
  end
  ```
  (Geçerli `zoneId`'nin `ZoneConfig.Zones`'ta var olup olmadığı Validators DIŞINDA,
  `ZoneProgressionService`'te doğrulanır — mevcut desenle TUTARLI.)

### TeleportToZoneRequest (RemoteEvent)

- **Amaç:** Oyuncu açık bir zone'a hızlı-seyahat eder (proposal §6 Teleport butonu — 0.6'da
  gizli/kilitli, 0.7'de fonksiyonel olacak).
- **Args:** `zoneId: string`.
- **Threat model (T-26 aday):** Kilitli-zone'a yetkisiz erişim — server, `unlockedZones[zoneId]`
  KONTROL ETMEDEN asla karakteri teleport ETMEZ (client "zoneId=future_zone_c" gönderse bile
  unlock yoksa REDDEDİLİR). Ayrıca konum-spoofing riski YOK çünkü teleport'un KENDİSİ
  server-authoritative bir CFrame ataması (client'a "git" DENMİYOR, server DOĞRUDAN taşıyor).
- **Rate limit — FİNALİZE:** `TELEPORT_REQUESTS_PER_WINDOW = 4`, `TELEPORT_RATE_LIMIT_
  WINDOW_SECONDS = 10` (MEVCUT `Config.ROLL_REQUESTS_PER_WINDOW=6`/`RATE_LIMIT_WINDOW_
  SECONDS=10` ile AYNI büyüklük mertebesinde — teleport roll'dan daha nadir bir eylem olduğu
  için biraz daha sıkı, aynı `RateLimiter` modülü/deseni yeniden kullanılır, yeni bir rate-limit
  mekanizması İCAT EDİLMEZ).
- **Validator taslağı:** `ZoneUnlockClaimRequest` ile AYNI şekil (tek string argüman).

### PotionActivateRequest (RemoteEvent + Result)

- **Amaç:** Envanterdeki bir potion'u aktifleştirir.
- **Args:** `potionType: string`.
- **Threat model (T-27 aday):** Sahiplik-dışı aktivasyon — server `potionInventory[potionType] >
  0` KONTROL ETMEDEN asla aktifleştirmez (mevcut `SalvageRequest`'in sahiplik-kontrolü
  `EconomyService`'te yapılma desenine TUTARLI, burada `PotionService`'te). Çift-aktivasyon race
  — `DataService.enqueue` seri-kuyruk deseni (mevcut RollService/ProgressionService ile AYNI)
  kullanılır, "yield yok, tek thread'de sıralı işlenir" varsayımı KORUNUR.
- **Rate limit — DEĞİŞTİRİLDİ (kullanıcı kararı, 2026-08-01):**
  `POTION_ACTIVATE_REQUESTS_PER_WINDOW = 2`, `POTION_ACTIVATE_WINDOW_SECONDS = 10` (önceki
  aday `5/10sn`'den DÜŞÜRÜLDÜ — aynı-tip süre-uzatma senaryosu hâlâ mümkün, yalnız daha sıkı bir
  spam tavanıyla; envanterdeki potion sayısı zaten doğal bir üst sınır koyduğu için düşük limit
  meşru kullanımı ENGELLEMEZ).
- **İdempotency ŞARTI (kullanıcı kararı, 2026-08-01, BAĞLAYICI):** `PotionActivateRequest`,
  MonetizationService'in `ProcessReceipt` desenindeki "check-önce → enqueue-içinde-işaretle →
  check-sonra" disiplinini İZLER — AMA `receipts` tablosunun KENDİSİ kullanılmaz (proposal §8
  bağlayıcı kuralı: `receipts` yalnız Developer Product). Somut mekanizma: client her aktivasyon
  denemesinde kısa ömürlü bir istek-nonce'u (UUID) gönderir; server bu nonce'u
  `Config.ACTIVE_ROLL_TTL_SECONDS` ile AYNI desende (mevcut RollService kilit-TTL mekanizması,
  YENİ bir mimari İCAT EDİLMEDEN) kısa süreli bellek-içi bir dedupe tablosunda tutar — AYNI
  nonce'lu ikinci bir istek (ağ tekrarı/çift-tıklama) `activePotions`'ı İKİNCİ KEZ
  GÜNCELLEMEZ/gücü ÇARPMAZ. Bu, aynı-tipin MEŞRU art arda aktivasyonuyla (§8, süre uzatma) ÇAKIŞMAZ
  çünkü ayırt edici anahtar nonce'tur, potion tipi değil — kullanıcı KASITLI olarak iki AYRI
  aktivasyon tıklaması yaparsa ikisi de FARKLI nonce taşır ve ikisi de işlenir (süre uzatma
  meşru kalır), yalnız TEK bir tıklamanın YANLIŞLIKLA iki kez server'a ulaşması engellenir. Kesin
  TTL değeri ve tablo implementasyonu MRNG-086'da kod-seviyesinde netleşir, bu belge yalnız
  ŞARTI ve mekanizma seçimini kayda geçirir.
- **Validator taslağı:** `ZoneUnlockClaimRequest` ile AYNI şekil (artı nonce alanı — MRNG-086'da
  kesinleşir).

### GetPotionState — KARAR VERİLDİ: AYRI REMOTE AÇILMAZ

- Zone durumu ile AYNI mantık: `GetProfileState`/`StateSync` payload'larına
  `potionInventory`+`activePotions` eklenir, yeni remote AÇILMAZ.

## 3. Mevcut remote'ların payload GENİŞLEMESİ (yeni remote DEĞİL, ama gözden geçirme gerekir)

- **StateSync:** `zoneId` (mevcut zone — proposal MRNG-082 gösterilen-odds paritesi için
  gerekli) + `potionInventory`/`activePotions` özet alanları eklenir. **Threat model notu:**
  StateSync zaten TÜM profil-türevi durumu client'a gönderiyor (T-20 sınıfı zaten kapsıyor) —
  yeni alan eklemek YENİ bir ifşa sınıfı AÇMAZ, ama payload boyutu büyür (performans notu,
  MRNG-088'de ölçülür).
- **GetProfileState:** Aynı şekilde genişler.

## 4. Fuzz test matrisi (her yeni remote için, MEVCUT `tools/` fuzz deseniyle TUTARLI)

| Remote | Fuzz senaryoları |
|---|---|
| ZoneUnlockClaimRequest | boş string, 65+ karakter string, sayı gönderme, nil, var-olmayan zoneId, zaten-açık zoneId (idempotency), eşik karşılanmamışken çağrı |
| TeleportToZoneRequest | ZoneUnlockClaimRequest ile AYNI + kilitli-zone'a çağrı (REDDEDİLMELİ) + hızlı-ardışık çağrı (rate-limit) |
| PotionActivateRequest | ZoneUnlockClaimRequest ile AYNI + envanterde 0 adet potion'la çağrı + aynı tipi 2 kez art arda FARKLI nonce'la (süre-uzatma testi, MRNG-086 kabul kriteriyle KESİŞİR) + AYNI nonce'la 2 kez art arda (idempotency/dedupe testi, YENİ — kullanıcı ŞARTI 2026-08-01) + 2/10sn rate-limit aşımı |

## 5. Frozen hook contract — DEĞİŞMEZ doğrulaması

`HookRegistry.CONTRACT_VERSION = 1` — 0.7 planlaması bu belgeyle DEĞİŞMEDİ. `ZONE_ENTER_
TRANSITION`/`ZONE_EXIT_TRANSITION` (zaten rezerve, `HookRegistry.luau:49-51`) 0.7'de GERÇEK zone
değişim bildirimine bağlanabilir (additive — yeni ID YOK, mevcut rezerve ID'ler kullanılıyor).
**Yeni bir hook ID EKLENMESİ gerekirse** (ör. `POTION_ACTIVATED` sunum kancası) bu additive bir
değişikliktir (CONTRACT_VERSION ARTMAZ, yalnız `HOOK_CONTRACT.md` tablosu güncellenir) — ama
YİNE DE bir ADR + kullanıcı onayı gerektirir (CLAUDE.md R-11), bu belge tarafından ÖNCEDEN
yetkilendirilmez.

## 6. Kabul kriteri (MRNG-079'un kapanışı için)

- [x] Her yeni remote için kesin isim/args/RemoteEvent-vs-RemoteFunction kararı verildi
      (`ZoneUnlockClaimRequest`/`TeleportToZoneRequest`/`PotionActivateRequest` = RemoteEvent;
      zone/potion DURUM okuma = yeni remote YOK, mevcut `GetProfileState`/`StateSync` genişler).
- [x] "Mevcut remote'a ekleme" vs "yeni remote" tercihleri KARARLAŞTIRILDI (§2).
- [x] T-24 → T-27 threat-model satırları `04_SECURITY_THREAT_MODEL.md`'ye eklenmeye HAZIR (bu
      belgede taslak olarak tam tanımlı; gerçek dosyaya ekleme MRNG-080+'de yapılır).
- [x] Her remote için Validator imzası TASLAK KODU (yukarıdaki gibi) hazır.
- [x] Fuzz matrisi TAM (§4).
- [x] Rate-limit stratejisi netleşti — Teleport 4/10sn, ZoneUnlockClaim 3/10sn,
      **PotionActivate 2/10sn (DEĞİŞTİRİLDİ, kullanıcı kararı 2026-08-01 — önceki aday 5/10sn'den
      düşürüldü)** (mevcut `RateLimiter` modülü yeniden kullanılır).
- [x] İdempotency ŞARTI — `ZoneUnlockClaimRequest` (mevcut no-op deseni) + `PotionActivateRequest`
      (YENİ: nonce-bazlı dedupe, `ACTIVE_ROLL_TTL_SECONDS` deseniyle tutarlı) MRNG-081/086 kabul
      kriterlerine eklendi (kullanıcı kararı, 2026-08-01).
- [x] Kullanıcı güvenlik incelemesi ONAYI alındı (2026-08-01, yukarıdaki değişiklik+şartla).
