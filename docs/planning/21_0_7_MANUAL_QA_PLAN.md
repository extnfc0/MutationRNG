# 21. 0.7 Manual QA Plan (MRNG-089)

Statü: PLANLAMA. Bu belge MRNG-088 (otomatik regresyon) TAMAMLANDIKTAN SONRA çalıştırılacak manuel
doğrulama listesidir. 0.6 kapanış disipliniyle TUTARLI: fiziksel-donanım maddeleri kapanışı BLOKE
ETMEZ, standing checklist olarak kalır.

## 1. Zone unlock akışı

- [ ] Ana Kavşak (`default`) her zaman erişilebilir, hiçbir unlock koşulu göstermiyor.
- [ ] Ember Grove kilit durumu HUD'da açıkça görünüyor (kilitli-buton deseni, MRNG-072 tutarlı
      kontrast + ikon).
- [ ] Eşiğe ulaşınca (gerçek oyun akışıyla, debug backdoor OLMADAN) unlock tetikleniyor.
- [ ] Unlock KALICI — rejoin sonrası zone hâlâ açık.
- [ ] Zaten açık bir zone'a tekrar "claim" isteği zararsız no-op (hata/duplicate ödül YOK).
- [ ] Kilitli bir zone'a fiziksel olarak girmeye çalışmak ya engelleniyor ya da roll/luck faydası
      SAĞLAMIYOR (server-authoritative doğrulama).

## 2. Zone-luck ve gösterilen-odds paritesi

- [ ] Upgrade panelindeki Odds listesi geçerli zone'a göre GERÇEK ZAMANLI güncelleniyor.
- [ ] Gösterilen olasılık ile gerçek roll dağılımı (büyük örneklemde) İSTATİSTİKSEL olarak eşleşiyor.
- [ ] luckLevel=0 + zone-bonus=0 + potion=0 durumunda 0.6 davranışıyla BİREBİR aynı (regresyon
      sıfır kontrolü — eski screen_capture'larla karşılaştırma).
- [ ] Zone/potion/upgrade Luck birlikte aktifken toplam bonus sert tavanı AŞMIYOR.

## 3. Upgrade track'leri (yeni)

- [ ] Her yeni track'in maliyet eğrisi Upgrade panelinde doğru gösteriliyor.
- [ ] Tavan (`maxLevel`) doğru reddediliyor.
- [ ] Yetersiz bakiye doğru reddediliyor.
- [ ] Mevcut Luck/RollSpeed/Storage track'leri (0.6'dan) HİÇBİR değişiklik göstermiyor.

## 4. Potion sistemi

- [ ] Potion envanterden aktifleştirilebiliyor (server-authoritative, client yalnız niyet).
- [ ] Aynı tip ikinci potion GÜCÜ ÇARPMIYOR, SÜREYİ UZATIYOR (yapılandırılmış tavana kadar).
- [ ] Farklı tip potion'lar EŞZAMANLI aktif olabiliyor.
- [ ] Aktif potion süresi HUD'da (üst-orta şerit, "yalnız aktif bilgi" ilkesi) doğru gösteriliyor.
- [ ] Oyuncu çıkış yapıp geri girdiğinde (rejoin) aktif potion süresi DOĞRU (offline geçen süre
      düşülmüş) devam ediyor.
- [ ] Süre dolduğunda etki gerçekten sona eriyor (RNG/roll-speed/shard-gain etkisi kalıcı KALMIYOR).
- [ ] Aynı kaynaktan (ör. günlük ödül) çift potion verilmesi (race/replay) ENGELLENİYOR.

## 5. Teleport ve UI wiring

- [ ] Teleport butonu artık fonksiyonel, yalnız AÇIK zone'lara izin veriyor.
- [ ] Kilitli zone'a teleport denemesi düzgün reddediliyor (sessiz hata YOK, kullanıcıya
      anlaşılır mesaj).
- [ ] Potions paneli artık gerçek envanter/aktivasyon arayüzü — 0.6'daki "0.7'de geliyor" mesajı
      KALDIRILDI.
- [ ] Mobil dokunma hedefleri (≥44px) yeni panellerde de korunuyor.
- [ ] Gamepad odak zinciri yeni panelleri KAPSIYOR (MRNG-072 GamepadFocusRing deseni).
- [ ] Rebirth HÂLÂ YOK (proposal §3 kesin kural — 0.7'de de eklenmez).

## 6. Migration ve rollback

- [ ] Gerçek (mock) v2 profili v3'e migrate ediliyor, TÜM eski veri korunuyor.
- [ ] İkinci migration çalıştırması idempotent (veri değişmiyor).
- [ ] Bozuk/eksik opsiyonel alanlı profil crash ETMİYOR.
- [ ] Rollback senaryosu (CURRENT_VERSION geri alma) dokümante edildiği gibi davranıyor.

## 7. Güvenlik regresyonu

- [ ] Her yeni remote (`ZoneUnlockClaimRequest`, `TeleportToZoneRequest`, `PotionActivateRequest`)
      fuzz matrisini (bkz. `20_0_7_SECURITY_AND_REMOTE_SPEC.md` §4) PASS.
      ediyor.
- [ ] Rate limiter yeni remote'larda da çalışıyor.
- [ ] `receipts` alanı potion/zone kaynaklarından HİÇ etkilenmiyor (yalnız Developer Product).

## 8. Performans ve leak

- [ ] Yeni zone geometrisi mobil/düşük-uç performans bütçesi içinde.
- [ ] Aktif potion zamanlayıcıları (çoklu, eşzamanlı) instance/connection SIZINTISI YARATMIYOR.
- [ ] Zone teleport sonrası kamera/karakter state'i temiz (MRNG-074 disipliniyle TUTARLI).
- [ ] StateSync payload büyümesi (zone+potion alanları eklendi) fark edilir bir gecikme YARATMIYOR.

## 9. Fiziksel donanım (kapanışı BLOKE ETMEZ — standing checklist, 0.6 disipliniyle tutarlı)

- [ ] Gerçek dokunmatik ekranda Potions/Teleport panelleri.
- [ ] Gerçek gamepad ile zone-seçici navigasyon.
- [ ] Gerçek çoklu-client'ta zone unlock/potion senkronizasyonu (bir oyuncunun unlock'u
      diğerini ETKİLEMEMELİ — her profil bağımsız).
- [ ] 30 dakikalık gerçek soak (zone geçişleri + potion döngüleri dahil).
- [ ] Published-place smoke test (yalnız kullanıcının açık publish talimatıyla, ADR-012).

## 10. Kapanış kriteri

MRNG-089 KAPANIR ancak §1–8 (ortam-içi doğrulanabilir TÜM maddeler) PASS olduğunda VE kullanıcı
`docs/handoffs/0.7_COMPLETION.md`'yi inceleyip onayladığında. §9 (fiziksel donanım) 0.6 kapanış
kararıyla TUTARLI şekilde kapanışı BLOKE ETMEZ.
