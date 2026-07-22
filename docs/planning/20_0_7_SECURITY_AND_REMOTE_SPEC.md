# 20. 0.7 Security, Remote, Validator, and Threat-Model Spec (MRNG-079)

Statü: PLANLAMA. CLAUDE.md kuralı: "yeni remote = threat model satırı + Validators şeması + fuzz
testi, üçü olmadan merge edilmez." Bu belge her üçünü TASLAK olarak sağlar; gerçek kod MRNG-080+'de
yazılır. Mevcut threat-model numaralandırması `docs/planning/04_SECURITY_THREAT_MODEL.md`'de
T-01'den T-23'e kadar dolu (repo'da doğrulandı) — 0.7 yeni tehditleri **T-24'ten başlar**.

## 1. Mevcut remote/Validator deseni (korunacak disiplin)

`Validators.luau` her remote için: (a) argüman sayısı/tip kontrolü, (b) `MAX_STRING_ARG_LENGTH=64`
sınırı, (c) yorum satırında hangi threat-model ID'sinin kapsandığı. Sahiplik/bakiye/idempotency
kontrolü Validators'ın DIŞINDA, ilgili Service'te (ör. `EconomyService`, `ProgressionService`)
yapılır — Validators yalnız **payload ŞEKLİ**. 0.7 remote'ları AYNI ikili ayrımı izler.

## 2. Yeni remote'lar (taslak — kesin isim/şekil MRNG-080+'de netleşir)

### ZoneUnlockStatusRequest (RemoteFunction, mevcut `GetProfileState` desenine dahil edilebilir)

- **Amaç:** Client'ın `unlockedZones` + mevcut zone-kilit ilerleme durumunu okuması.
- **Alternatif:** Yeni remote AÇMAK yerine, MEVCUT `GetProfileState` payload'ına `unlockedZones`
  eklemek (proposal'ın "yeni remote EKLEMEDEN mevcut sözleşmeyi genişlet" tercihine daha uygun —
  **önerilen**, StateSync/GetProfileState zaten TÜM profil özetini taşıyan genel-amaçlı
  remote'lar).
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
  `unlockedZones[zoneId]` zaten true ise erken çıkış).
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
- **Rate limit:** MEVCUT `RateLimiter` deseni (RollRequest'in `Config.ROLL_REQUESTS_PER_WINDOW`
  benzeri) — teleport spam'ini önlemek için ayrı bir pencere/limit (MRNG-079'da kesinleşir).
- **Validator taslağı:** `ZoneUnlockClaimRequest` ile AYNI şekil (tek string argüman).

### PotionActivateRequest (RemoteEvent + Result)

- **Amaç:** Envanterdeki bir potion'u aktifleştirir.
- **Args:** `potionType: string`.
- **Threat model (T-27 aday):** Sahiplik-dışı aktivasyon — server `potionInventory[potionType] >
  0` KONTROL ETMEDEN asla aktifleştirmez (mevcut `SalvageRequest`'in sahiplik-kontrolü
  `EconomyService`'te yapılma desenine TUTARLI, burada `PotionService`'te). Çift-aktivasyon race
  — `DataService.enqueue` seri-kuyruk deseni (mevcut RollService/ProgressionService ile AYNI)
  kullanılır, "yield yok, tek thread'de sıralı işlenir" varsayımı KORUNUR.
- **Validator taslağı:** `ZoneUnlockClaimRequest` ile AYNI şekil.

### GetPotionState (RemoteFunction, ALTERNATİF: GetProfileState'e ekleme — ÖNERİLEN)

- Zone durumu ile AYNI mantık: yeni remote AÇMAK yerine `GetProfileState`/`StateSync`
  payload'larına `potionInventory`+`activePotions` eklemek TERCİH EDİLİR.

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
| PotionActivateRequest | ZoneUnlockClaimRequest ile AYNI + envanterde 0 adet potion'la çağrı + aynı tipi 2 kez art arda (süre-uzatma testi, MRNG-086 kabul kriteriyle KESİŞİR) |

## 5. Frozen hook contract — DEĞİŞMEZ doğrulaması

`HookRegistry.CONTRACT_VERSION = 1` — 0.7 planlaması bu belgeyle DEĞİŞMEDİ. `ZONE_ENTER_
TRANSITION`/`ZONE_EXIT_TRANSITION` (zaten rezerve, `HookRegistry.luau:49-51`) 0.7'de GERÇEK zone
değişim bildirimine bağlanabilir (additive — yeni ID YOK, mevcut rezerve ID'ler kullanılıyor).
**Yeni bir hook ID EKLENMESİ gerekirse** (ör. `POTION_ACTIVATED` sunum kancası) bu additive bir
değişikliktir (CONTRACT_VERSION ARTMAZ, yalnız `HOOK_CONTRACT.md` tablosu güncellenir) — ama
YİNE DE bir ADR + kullanıcı onayı gerektirir (CLAUDE.md R-11), bu belge tarafından ÖNCEDEN
yetkilendirilmez.

## 6. Kabul kriteri (MRNG-079'un kapanışı için)

- [ ] Her yeni remote için kesin isim/args/RemoteEvent-vs-RemoteFunction kararı verildi.
- [ ] "Mevcut remote'a ekleme" vs "yeni remote" tercihleri (bu spec'in önerileri) onaylandı.
- [ ] T-24 → T-2N threat-model satırları `04_SECURITY_THREAT_MODEL.md`'ye eklenmeye HAZIR.
- [ ] Her remote için Validator imzası TASLAK KODU (yukarıdaki gibi) hazır.
- [ ] Fuzz matrisi TAM (§4).
- [ ] Rate-limit stratejisi (teleport için özellikle) netleşti.
- [ ] Kullanıcı güvenlik incelemesi ONAYI alındı.
