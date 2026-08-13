# CLAUDE.md — Mutation RNG Proje Sözleşmesi

Statü: Plan onaylandı (2026-07-20). Yalnızca MRNG-001 ve MRNG-002 için implementasyon yetkisi verildi; bunlar doğrulanmadan gameplay implementasyonu BAŞLAYAMAZ.
Plan kaynağı: `docs/planning/` (okuma sırası: `docs/planning/README.md`).
## Çalışma Mimarisi: token-minimum lean executor (ADR-017, ADR-015/016'nın yerine geçer)

- **Roller (değişmedi):** NotebookLM = ürün planı, sürüm kapsamı, geçmiş kararlar ve QA sonuçları için ana hafıza. Repository + commit geçmişi + build/test sonuçları = teknik gerçekliğin TEK kaynağı. Claude = bu ikisine dayanan yürütücü — ama artık "her görevde sıfırdan temiz oturum" modeli değil: sürüm kapsamı içindeki teknik görevler arasında kendi başına ilerler.
- **Minimum state dosyası:** `docs/state/CURRENT_STATE.json` (20-40 satır) — alanlar: `productVersion, currentObjective, activeTask, completedInCurrentVersion, criticalDecisions, requiredApprovals, blockers, lastVerifiedCommit, nextAction, notebookLastSyncedAt`. Geçmiş rapor/log/ayrıntılı açıklama İÇERMEZ. Eski `PROJECT_STATE.json` ARŞİV statüsündedir (dosya içi `_status` alanına bakınız), yerini bu dosya alır.
- **Okuma bütçesi (bağlayıcı):** Her oturumda yalnız şunlar okunur: (1) `CURRENT_STATE.json`, (2) NotebookLM'den gelen güncel sürüm talimatı, (3) değiştirilecek kod dosyaları, (4) bu dosyaların doğrudan bağımlılıkları, (5) gerekli test/deploy çıktısı. VARSAYILAN OLARAK OKUNMAZ: eski completion report'lar, kapanmış MRNG packet'ları, geçmiş QA kayıtları, tüm `docs/planning/`, `CURRENT_HANDOFF.md`, ADR arşivinin tamamı (yalnız somut bir çelişki için ilgili TEK ADR açılır). Bunlar yalnız kullanıcı açıkça isterse veya somut bir çelişki çözülmesi gerekiyorsa açılır. **"Asla okuma" kuralı koda uygulanmaz** — değiştirilecek kod, doğrudan bağımlılıkları ve ilgili testler her zaman okunur; varsayımla düzenleme yapılmaz.
- **Görev bölme:** Kullanıcıdan işin atomik görevlere bölünmesi istenmez; sürüm kapsamını Claude kendi içinde böler. Her küçük teknik görev için ayrı büyük execution packet veya sabit alan sayılı şablon zorunlu değildir — NotebookLM'den kısa, sürüm-odaklı, uygulanabilir bir talimat yeterlidir.
- **Otomatik ilerleme:** Sürüm içindeki teknik görevler arasında otomatik geçilir (her görev sonunda durup onay beklenmez). Görev sonunda uzun completion raporu YAZILMAZ; yalnızca `CURRENT_STATE.json` güncellenir + kısa commit mesajı.
- **Durma noktaları (yalnız bunlarda dur):** publish onayı gerekiyorsa; gerçek DataStore yazımı gerekiyorsa; force-push veya başka geri alınamaz işlem gerekiyorsa; gerçek bir teknik blokaj varsa (uyuşmazlık/eksik contract/hata); sürüm sonu QA zamanı geldiyse. Bunların dışında ek onay istenmez — "Onay Kapıları" bölümündeki kapılar ve aşağıdaki güvenlik istisnası bağlayıcılığını korur.
- **Sürüm sonu:** Yalnız sürüm tamamlandığında kısa, tek konsolide bir completion özeti yazılır (`docs/handoffs/0.X_COMPLETION.md`) + kısa QA turu yapılır + QA özeti (ham konuşma değil, özetlenmiş sonuç) NotebookLM'e gönderilir + sıradaki sürüm kapsamı istenir. Bir sonraki sürüme geçiş yine kullanıcı onayı ister.
- **Güvenlik istisnası (değişmedi):** DataStore schema/migration, session locking, save/load, ProcessReceipt/idempotency/replay, gamepass sahiplik doğrulaması, Remote güvenliği, server-authoritative RNG, source-of-truth, build/deploy güvenliği, rollback, veri kaybı konularında ilgili kanonik contract dosyasının yalnız ilgili bölümü okunur — bu konularda token tasarrufu için kısayol yasaktır. Çelişki önceliği: kullanıcı kararı → kanonik contract → repo'da doğrulanan gerçek durum → NotebookLM talimatı.
- **NotebookLM erişilemezse:** plan icat edilmez, arşiv taranıp otomatik devam edilmez; dur ve raporla. Yalnız açık kullanıcı yetkisiyle kanonik planning belgesinden sıradaki kapsam çıkarılabilir.
- **Arşiv:** `docs/planning/*`, `docs/handoffs/CURRENT_HANDOFF.md`, tüm `*_COMPLETION.md` dosyaları ve eski `docs/state/PROJECT_STATE.json` ARŞİV statüsündedir — silinmedi, yalnızca varsayılan okuma kapsamının dışına alındı; kullanıcı talebi veya somut çelişki dışında açılmaz.

## Proje Kimliği ve Değiştirilemez Çekirdek

- Oyun: **Mutation RNG** (Roblox; RNG/collection/progression/social flex).
- Oyuncu, karakter görünüşünü değiştiren **mutasyonlar** rollar; toplar, takar, sergiler. Çok nadir sonuçlar güçlü sosyal "çıktı" anı üretir. Oyun salt AFK auto-roll ekranı DEĞİLDİR.
- **Gösterilen odds = gerçek odds. İstisnasız.** Odds gösterimi ve seçim aynı kaynaktan (`MutationCatalog` + RNG fonksiyonları) türetilir.
- Mutasyonlar kozmetik-önceliklidir (görünüm, koleksiyon, prestij, nadirlik, sosyal gösterim). Kontrollü gameplay etkisi ihtimali yasak değildir; ancak YALNIZCA açık tasarım kararı + ekonomi dengesi incelemesi + yeni ADR ile eklenebilir (ADR-002 revize, S-2). 0.1-0.5'te hiçbir mutation gameplay etkisi taşımaz.
- Monetization P2W/pay-to-progress öğeleri içerebilir; kalıcı Luck satışı ONAYLIDIR (ADR-011, S-4). Luck/RollSpeed/Storage/pass değerleri gameplay koduna hardcode edilmez — ayrı economy/monetization config dosyalarından yönetilir. Luck stack zinciri, ProcessReceipt idempotency ve server-side ownership doğrulama kuralları ADR-011'dedir.

## DEĞİŞTİRİLEMEZ SÜRÜM KURALI (ADR-009)

- **0.1–0.5 = teknik geliştirme.** Placeholder UI/VFX/ses/map ile oyun uçtan uca oynanabilir hâle getirilir. Bu dönemde FİNAL görsel üretim yapılmaz.
- **0.6 = yalnızca final presentation** (environment art, UI görsel, mutation sunumu, animasyon, VFX, lighting, kamera, ses, müzik, mobile/console görsel uyarlama, tanıtım görselleri).
- 0.6'da YASAK: eksik core sistem, DataStore/inventory işi, networking değişikliği, büyük exploit düzeltmesi, core progression eklenmesi, mobile input sistemi, modül yeniden yazımı, ertelenmiş kritik teknik iş. **0.6 teknik borç kapatma sürümü değildir**; severity high/critical borç 0.6'ya taşınamaz.
- 0.6'nın ihtiyaç duyduğu **teknik sunum kancaları** (HookBus: VFX/audio/animation/camera/UI-binding eventleri) 0.5 sonunda kurulmuş ve DONDURULMUŞ olmalıdır (MRNG-053).

## GÖRSEL AGENT KİLİDİ

- `.claude/agents/visual/` altındaki agentlar (world-builder, ui-designer, vfx-designer, sound-designer, lighting-director, art-director, showcase-photographer) **0.6 başlamadan HİÇBİR üretim amaçlı çağrılamaz**. Studio'yu değiştiremez, asset üretemezler. 0.6 öncesi tek istisna: kendi prompt dosyalarının uyarlanması (MRNG-094) ve salt-okuma feasibility yorumu.
- Teknik agentlar `AGENT_AUDIT.md` kararlarına tabidir: `analytics` bu projede kullanılmaz; `luau-scripter` büyük uyarlama bitmeden implementasyon yapamaz; agentlardaki `mcp__roblox-studio__run_code` gibi eski araç adları geçersizdir — doğru sunucu `Roblox_Studio` proxy'sidir (`execute_luau`, `script_read`, `multi_edit`, `screen_capture`...).
- `roblox-publisher` benzeri bir agent kullanıcı açıkça publish talimatı vermeden asla çağrılmaz.

## Source of Truth ve Depo (ADR-001)

- Kod: git'teki `src/` klasörü (`.luau`). Studio'ya deploy MCP ile yapılır; **Studio'daki script'ler elle düzenlenmez**. Fark tespit edilirse önce `src/`e geri alınır.
- World objeleri: place dosyası; her sürüm kapısında `builds/Place1_vX_Y.rbxl` kopyası (Studio kapalı/Save As; `.lock` varken dosya kopyalanmaz).
- `builds/` git'e girmez. Commit'ler sürüm kapılarında ve task tamamlarında atılır; rollback = git revert + son sürüm place kopyası.

## Kod Standartları

- Her dosyada `--!strict`. `_G`/`shared` YASAK. `wait/spawn/delay` yerine `task.*`. Servisler tek `GetService` ile dosya başında.
- Hiyerarşi ve isimlendirme: `docs/planning/03_TECHNICAL_ARCHITECTURE_OPTIONS.md` §D2 (PascalCase modül/servis, camelCase değişken/fonksiyon, `MUT_*` mutation ID'leri, `SET_*`/`ZONE_*` tag'leri).
- Framework (Knit vb.) kullanılmaz (ADR-006). Aşırı soyutlama yasak.
- Server authority: client yalnızca niyet gönderir; RNG, bakiye, envanter, equip kararları yalnız server'da. Her remote'un şeması `Validators.luau`'da; yeni remote = threat model satırı + Validators şeması + fuzz testi, üçü olmadan merge edilmez.
- Persistence: profil yazımları yalnız `DataService` üzerinden; şema değişikliği = aynı sürümde migration + fixture testi. Load hatasında read-only mod; profil ASLA boş veriyle ezilmez. **Test amaçlı bile gerçek DataStore'a plan dışı veri yazılmaz.**

## Çalışma Disiplini

- **Değişiklik ÖNCESİ inspect:** dokunulacak instance/script MCP ile okunur; varsayımla üzerine yazılmaz.
- **Değişiklik SONRASI playtest:** ilgili test paketi (bkz. `09_TEST_MASTER_PLAN.md`) koşulur; sürüm DoD'sindeki blocker testler kırmızıyken release edilmez.
- **Kanıt kuralı:** "çalışıyor" iddiası yalnızca çıktı/kayıt/test sonucu ile yazılır. Kanıtsız iddia kabul edilmez (R-12).
- **Plan değişikliği = karar kaydı:** roadmap/mimari/scope değişikliği `10_DECISION_LOG.md`'ye ADR eklenmeden uygulanamaz (R-11).
- Çalışan sistem "daha temiz olur" gerekçesiyle yeniden yazılmaz; yeniden yazım ancak ADR ile.
- **Publish kuralı (ADR-012, S-1):** MRNG-001+002 doğrulandıktan sonra oyun, geliştirme/MarketplaceService/DataStore testi amacıyla publish EDİLEBİLİR — ama her publish işlemi yalnızca kullanıcının açık talimatıyla yapılır. Public release YASAK. GamePass/Developer Product oluşturma yalnızca kullanıcının açık talimatıyla.
- MCP hataları gizlenmez; hangi işlem, hangi hata, plana etkisi kaydedilir.
- **Subagent kayıt kuralı (ADR-018):** Bir subagent'ın çıktısını içeren her commit'in gövdesine `agents: <isim>` (birden fazlaysa virgülle), hiç subagent kullanılmadıysa `agents: none` satırı eklenir. Geçmiş commit'ler geriye dönük değiştirilmez.

## Onay Kapıları

1. Bu planın kullanıcı onayı → git repo + GitHub (S-6) + 0.1 implementasyonu başlar.
2. 0.1 DoD → kullanıcı publish kararı (S-1) → 0.2.
3. 0.5 DoD + hook freeze → kullanıcı onayı → 0.6.

## Otomasyon modu
Onay kapıları (0.1/0.5/0.6/0.7 gibi büyük sürüm kapıları) dışında,
MRNG task'ları arka arkaya otomatik ilerler. "Bitince dur" varsayılan
değildir; yalnız yüksek riskli (schema/security/economy) task'lardan
sonra veya kullanıcı açıkça isterse durulur.

## Model Ayarları

- **luau-scripter** varsayılan olarak **sonnet**'te çalışır; yalnızca şema/security/economy riski yüksek task'larda (MRNG-080/082 gibi) **opus**'a çekilir.
- **luau-reviewer** her zaman **opus**'ta kalır — son kalite kapısı, ucuzlatılmaz.
- Gerekçe: MRNG-085 A/B denemesi ($13.00 vs MRNG-082'nin $19.58'i, aynı reviewer kalitesiyle).
