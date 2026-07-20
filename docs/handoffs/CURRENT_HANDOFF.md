# CURRENT_HANDOFF — Mutation RNG Kanonik Devir Belgesi

Son güncelleme: 2026-07-20 (MRNG-001 + MRNG-002 tamamlanması)
Bu belge her milestone sonunda güncellenir (ADR-014). Çalışmaya devam etmek için önce
CLAUDE.md, sonra bu belge okunur.

## 1. Projenin mevcut sürümü

Pre-0.1 (altyapı kuruldu; 0.1 gameplay implementasyonu HENÜZ yetkilendirilmedi).

## 2. Tamamlanan son task

MRNG-002 (build/deploy akışı). Ondan önce MRNG-001 (git/GitHub kurulumu).

## 3. Tamamlandığı doğrulanan maddeler

- Git repo `main` branch'iyle kuruldu; ilk commit `a26e0f7` (42 dosya; docs + CLAUDE.md + src/tools iskeleti).
- `.gitignore` doğrulandı: `git check-ignore` ile `cookies.txt`, `Place1.rbxl`, `Place1.rbxl.lock`, `builds/` dışarıda; `git ls-files`te hassas dosya yok.
- S-1/S-2/S-4/S-6 kullanıcı kararları ADR'lere işlendi (ADR-002 revize, ADR-008 iptal, ADR-011..014 yeni; 11_OPEN_QUESTIONS ve CLAUDE.md hizalandı).
- Deploy round-trip KANITLANDI: `src/ReplicatedStorage/Shared/DeployCheck.luau` MCP `multi_edit` ile Studio'ya yazıldı, `script_read` + checksum ile geri doğrulandı — yerel ve Studio: len=749, checksum=1195772839 (bayt-eşit, Türkçe karakter/escape/tab dahil); modül `require` ile çalıştı; sonra Studio'dan silindi (RS child sayısı=0).
- Place kimliği kaydedildi: DataModel `Place1.rbxl`, PlaceId=0, GameId=0 (docs/DEPLOY.md).

## 4. Mevcut repository ve Studio durumu

- Repo: `D:\MutationRNG`, branch `main`. GitHub remote durumu: bu belgenin commit'i sırasındaki son duruma bakın (§16 sonrası rapor); `gh` CLI kuruldu, kullanıcı login'i gerekiyordu.
- Studio: `Place1.rbxl` açık (Edit modu). MRNG-002 testi geçici modül oluşturup SİLDİ; Studio'da kalıcı hiçbir değişiklik yok, place dosyası kaydedilmedi/değişmedi.
- Place yedeği: `builds/Place1_pre_0_1.rbxl` hedefleniyor — Studio kapatılmadan alınamaz (V-9); durumu §8'e bakın.

## 5. Güncel mimari

`docs/planning/03_TECHNICAL_ARCHITECTURE_OPTIONS.md` (D1-D10). Özet: hibrit source-of-truth
(git `src/` = kod, place = world); servis tabanlı server (framework yok, ADR-006); D2 hedef
hiyerarşisi; iki aşamalı tamsayı-weight RNG (ADR-005); ProfileStore persistence (ADR-004).
Henüz hiçbir gameplay modülü yazılmadı.

## 6. Aktif contract'lar

- `src/` yol eşlemesi ve LF/UTF-8 kuralı: `src/README.md`.
- Deploy prosedürü (ön kontrol → yazım → bayt-eşitlik doğrulaması → kayıt): `docs/DEPLOY.md`.
- Branch/commit/rollback: `docs/GIT_WORKFLOW.md`.
- Monetization contract listesi + Luck stack bileşenleri: ADR-011 (10_DECISION_LOG.md).

## 7. Değiştirilemeyecek kararlar

- Gösterilen odds = gerçek odds, istisnasız (ADR-005).
- 0.1-0.5 teknik / 0.6 yalnız presentation; görsel agent kilidi (ADR-009).
- Server authority + remote'lar için Validators/threat-model/fuzz üçlüsü (CLAUDE.md).
- Studio script'leri elle düzenlenmez (ADR-001); `.lock` varken place kopyalanmaz (V-9).
- Publish ve GamePass/DevProduct oluşturma yalnız kullanıcı talimatıyla (ADR-011/012).

## 8. Açık riskler

- Place dosyasının git dışı olması: tek kopya + `builds/` yedeğine bağımlı; GitHub'a place yedeği itilmiyor (kullanıcı kararı bekliyor, §15).
- Place yedeği Studio açıkken alınamıyor; Studio kapatılmadan MRNG-001'in yedek maddesi tamamlanamaz (§15).
- GitHub push kullanıcı `gh auth login` yapmadan gerçekleşemez (§15).
- R-15 (deploy drift): round-trip kanıtlandı ama süreç disiplinle korunmalı — her deploy sonrası doğrulama zorunlu.

## 9. Teknik borçlar

Yok (kod tabanı henüz DeployCheck + tools scriptlerinden ibaret).

## 10. Bilinen bug'lar

Yok.

## 11. Sonraki task

MRNG-003 (bkz. `docs/planning/07_IMPLEMENTATION_BACKLOG.md`) — **kullanıcı yetkisi HENÜZ YOK**;
kullanıcı yalnızca MRNG-001/002 için yetki verdi. Başlamadan önce kullanıcı onayı alınmalı.

## 12. Sonraki task'ın kabul kriterleri

Backlog'daki MRNG-003 satırı + 0.1 DoD (06_VERSION_ROADMAP). Onay öncesi ayrıntılandırılmaz.

## 13. Okunması gereken minimum dosyalar

CLAUDE.md → bu belge → 07_IMPLEMENTATION_BACKLOG.md (ilgili satır) → 03_TECHNICAL_ARCHITECTURE_OPTIONS.md (ilgili bölüm) → gerekirse 12_RISK_REGISTER / 13_PLAN_VALIDATION_REPORT ilgili bölümü.

## 14. Okunmaması gereken veya eski kalan belgeler

- `02_GAME_DESIGN_FOUNDATION.md` §C6 tablosu — S-4 ile REVİZE (kanonik: ADR-011).
- `.claude/MUTATION_RNG_*` prompt/handoff dosyaları — tarihsel; güncel devir bu belgedir.
- 11_OPEN_QUESTIONS'ın S-1/S-2/S-4/S-6 satırları karara bağlandı; ADR'ler kanonik.

## 15. Kullanıcıdan karar/aksiyon bekleyen noktalar

1. Place yedeği için Studio'nun kapatılması (sonra `tools\backup-place.ps1 -Label pre_0_1`).
2. GitHub push için `gh auth login` (kullanıcı hesabıyla; repo `MutationRNG` private oluşturulacak).
3. Place yedeklerinin GitHub'a da itilip itilmeyeceği (şu an: itilmiyor, ADR-001).
4. MRNG-003 implementasyon yetkisi.
5. Publish zamanı (ADR-012 çerçevesinde, ayrı açık talimat gerekli).

## 16. Son commit hash'i

`a26e0f7` (MRNG-001). Bu belge ve MRNG-002 çıktılarının commit'i onu takip eder — güncel için `git log --oneline -3`.

## 17. Son build sonucu

Build = place + src eşleşmesi. Henüz gameplay kodu yok; round-trip testi BAŞARILI (2026-07-20, len=749/checksum=1195772839 eşit).

## 18. Son deploy sonucu

MRNG-002 doğrulama deploy'u BAŞARILI ve geri alındı (geçici modül silindi). Kalıcı deploy edilmiş script yok.

## 19. Studio ile repository senkronizasyon durumu

SENKRON: Studio'da hiçbir kalıcı script yok; `src/`te yalnız DeployCheck.luau (kasıtlı olarak deploy edilmemiş durumda). Drift yok.

## 20. NotebookLM'e sorulacak önerilen kısa prompt

"Mutation RNG projesinde MRNG-001 ve MRNG-002 tamamlandı. CURRENT_HANDOFF.md, ilgili planning belgeleri, risk register ve validation raporunu temel al. Bir sonraki task olan MRNG-003 için: amacı, ön koşulları, uygulanacak sıralı adımları, değiştirilecek dosyaları, korunacak contract'ları, güvenlik kontrollerini, testleri, kabul kriterlerini, açık riskleri, yapılmaması gerekenleri çıkar. Daha önce tamamlanan aşamaları yeniden planlama. Repository'nin tamamını yeniden analiz etmeyi isteme. Yalnızca bir sonraki task'ın uygulanması için gereken bağlamı kullan."
