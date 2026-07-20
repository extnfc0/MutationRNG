# CLAUDE.md — Mutation RNG Proje Sözleşmesi

Statü: Plan onaylandı (2026-07-20). Yalnızca MRNG-001 ve MRNG-002 için implementasyon yetkisi verildi; bunlar doğrulanmadan gameplay implementasyonu BAŞLAYAMAZ.
Plan kaynağı: `docs/planning/` (okuma sırası: `docs/planning/README.md`).
## Çalışma Mimarisi: NotebookLM ana hafıza, Claude stateless executor (ADR-015)

- Her yeni task/sürüm başında ÖNCE NotebookLM'e danışılır; yalnızca o task'ın self-contained **execution packet**'ı alınır ve uygulanır. Task başında CURRENT_HANDOFF.md, eski completion report'lar, tamamlanmış sürüm planları, tüm docs/planning, tüm risk register/validation OKUNMAZ.
- Okunabilecekler: execution packet; packet'ta belirtilen kod dosyaları; değiştirilecek modüller + doğrudan bağımlılıkları; ilgili config/test dosyaları; hata çözümü için zorunlu sınırlı ek dosyalar; CLAUDE.md'nin ilgili bölümü. Packet'ta bilgi eksikse toplu tarama DEĞİL, NotebookLM'e tek hedefli soru sorulur.
- Her task temiz oturum gibi ele alınır; önceki oturum hafızasına güvenilmez. Kod tabanı gerçek durumu doğrulamak için okunabilir; NotebookLM ile gerçek kod çelişirse uyuşmazlık raporlanır + hedefli doğrulama sorusu sorulur. NotebookLM planning belgeleri ve açık kullanıcı kararlarının üstüne geçemez, yeni kapsam icat edemez, 0.6 sınırlarını değiştiremez.
- Task sonunda `docs/handoffs/MRNG-XXX_COMPLETION.md` yazılır (write-only; sonraki task'ta geri okunmaz), NotebookLM kaynaklarına işlenir ve NotebookLM güncelleme prompt'u üretilir. `CURRENT_HANDOFF.md` yalnızca NotebookLM ingestion index'i + durum göstergesidir.
- Güvenlik istisnası (DataStore schema/migration, ProcessReceipt idempotency, Remote güvenlik, save/load-session locking, source-of-truth/deploy, veri kaybı, rollback): packet özeti yetersizse yalnızca ilgili kanonik contract dosyasının gerekli bölümü okunur.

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

## Onay Kapıları

1. Bu planın kullanıcı onayı → git repo + GitHub (S-6) + 0.1 implementasyonu başlar.
2. 0.1 DoD → kullanıcı publish kararı (S-1) → 0.2.
3. 0.5 DoD + hook freeze → kullanıcı onayı → 0.6.
