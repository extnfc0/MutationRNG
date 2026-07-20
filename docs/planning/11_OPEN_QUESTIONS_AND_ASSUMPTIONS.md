# 11 — Açık Sorular ve Varsayımlar

Tarih: 2026-07-20 · Güncelleme: 2026-07-20 — S-1, S-2, S-4, S-6 kullanıcı tarafından KARARA BAĞLANDI (bkz. ADR-011..013 ve ADR-002 revizyonu).

## A. Kullanıcı Kararı Gerektiren Sorular (oyun kimliğini/operasyonu etkiler)

| ID | Soru | Durum |
|---|---|---|
| S-1 | Publish zamanı/amacı | **KARAR (2026-07-20):** MRNG-001+002 tamamlandıktan sonra geliştirme/MarketplaceService/DataStore testi amacıyla publish edilebilir; public release YOK. → ADR-012 |
| S-2 | Mutation modeli | **KARAR (2026-07-20):** Hibrit slot + nadir FullForm ONAYLI. Kozmetik-öncelikli; kontrollü gameplay etkisi ihtimali yasak değil — yalnızca açık tasarım kararı + ekonomi incelemesi + yeni ADR ile. → ADR-002 (revize) |
| S-3 | Oyunun görünür adı "Mutation RNG" mi kalacak? | AÇIK — 0.6 başında kesinleşir (öneri: çalışma adı kalsın) |
| S-4 | Monetization ilkeleri | **KARAR (2026-07-20):** P2W/pay-to-progress serbest; kalıcı Luck satışı ONAYLI; "×2 potion tavanı" iptal; değerler config-driven. → ADR-011 |
| S-5 | Closed alpha nasıl dağıtılacak (arkadaş listesi / grup / link)? | AÇIK — 0.5 öncesi kararlaştırılır (öneri: grup + davet) |
| S-6 | GitHub reposu | **KARAR (2026-07-20):** `MutationRNG`, private. → ADR-013 |

## B. Varsayımla Çözülen Konular (Assumptions — itiraz edilmezse geçerli)

| ID | Varsayım | Dayanak/Not |
|---|---|---|
| V-1 | Rig R15'tir (yeni Baseplate şablon varsayılanı); 0.1'de solo Play ile teyit edilecek (MRNG-004) | StarterPlayer property'si plugin bağlamından okunamadı (00 raporu) |
| V-2 | Hedef platform önceliği: telefon > PC > tablet > console; bütçeler mobile-first | Tür ortalaması (RNG oyunlarının kitlesi) |
| V-3 | Tek soft currency (Shards) yeterli; ikinci premium para birimi 0.x'te açılmaz | Ekonomi sadeliği; C6 ile uyum |
| V-4 | Sunucu boyutu başlangıçta 15 | 05 bütçe analizi; 0.4 testiyle kalibre |
| V-5 | Rarity katmanları 5 adet başlar (Common/Uncommon/Rare/Epic/Legendary) + genişleme alanı | RarityConfig tek dosyada; katman ekleme content işi |
| V-6 | İlk roll garantili Uncommon (FTUE) ve bu garanti odds ekranında açıkça yazılır | C4 şeffaflık ilkesiyle uyum |
| V-7 | Dil: oyun içi metinler İngilizce başlar (global keşfedilebilirlik); yerelleştirme post-launch | Tür standardı |
| V-8 | ClaudeBlox agent dosyaları uyarlanana kadar implementasyon ana Claude tarafından yürütülür | AGENT_AUDIT kararları |
| V-9 | `Place1.rbxl.lock` mevcutken place dosyası kopyalanmaz; build kopyaları Save As ile alınır | 01 §4 |
| V-10 | AFK oturumlar Roblox varsayılan 20 dk kick'ine bırakılır; ek AFK sistemi 0.x'te yazılmaz | T-12 kabul edilen kalan risk |

## C. Bilinçli Ertelenen Kararlar

| Karar | Zaman | Not |
|---|---|---|
| Rojo'ya geçiş | 0.3 başı | ADR-001 kapısı |
| FullForm final tekniği | 0.6 başı | ADR-003-R1 |
| KPI hedef değerleri | Alpha verisi sonrası | 02 son bölüm |
| Trading | Post-launch | ADR-007 |
| Battle pass / event operasyonu | Post-launch | C3/C6 |
