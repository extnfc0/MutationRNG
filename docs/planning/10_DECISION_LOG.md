# 10 — Karar Kayıtları (ADR)

Format: Karar / Tarih / Durum / Bağlam / Seçenekler / Seçim / Neden / Sonuçlar / Geri dönüş koşulu.
Durumlar: ÖNERİLDİ (kullanıcı onayı bekliyor) · KABUL · İPTAL · REVİZE (yerine geçen ADR belirtilir).

> 2026-07-20: Kullanıcı planlama paketini ve validation sonuçlarını genel olarak onayladı; S-1/S-2/S-4/S-6 kararlarını verdi. ADR-001, 003, 004, 005, 006, 007, 010 bu genel onayla KABUL'e geçti. ADR-002 revize edilerek KABUL (S-2), ADR-008 İPTAL edilip yerini ADR-011 aldı (S-4). Yeni: ADR-011 (monetization), ADR-012 (publish, S-1), ADR-013 (GitHub, S-6), ADR-014 (NotebookLM/handoff süreci).

---

## ADR-001 — Source of truth: Hibrit (git `src/` = kod, place = world)
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Bağlam: Repo yok; place binary ve tek kopya; MCP proxy mevcut; Rojo kurulu değil.
- Seçenekler: Studio-first / Rojo filesystem-first / Hibrit (03 §D1).
- Seçim: Hibrit. Neden: solo+Claude Code akışında en az sürtünme; kod git güvencesinde; Rojo'ya geçiş kapısı açık (0.3 başı, kriter: >40 script veya tekrarlayan deploy hatası).
- Sonuç: `src/`, `tools/`, `builds/` yapısı; deploy komutu MRNG-002; Studio'daki script'lere elle dokunma yasağı.
- Geri dönüş: deploy akışı 0.1'de güvenilir çalışmazsa Rojo'ya erken geçiş.

## ADR-002 — Mutation modeli: hibrit slot + nadir FullForm; kozmetik-öncelikli
- Tarih: 2026-07-20 · Durum: KABUL (S-2 kullanıcı kararı, 2026-07-20 — revize edilmiş haliyle)
- Seçenekler ve analiz: 02 §C1.
- Sonuç: hibrit slot sistemi + yalnızca çok nadir mutasyonlarda FullForm. Katalog `slot` alanı; ilerleme Luck/Speed/Storage ekseninde. Mutasyonlar temel olarak görünüm, koleksiyon, prestij, nadirlik ve sosyal gösterim sağlar.
- REVİZYON (S-2): "güç veren mutation ASLA olmaz" hükmü kaldırıldı. İleride bazı mutasyonlara **kontrollü gameplay etkileri** verilmesi ihtimali yasak değildir; ancak böyle bir etki YALNIZCA açık bir tasarım kararı + ekonomi dengesi incelemesi + yeni ADR ile eklenebilir. Varsayılan durum kozmetiktir; 0.1-0.5 kapsamında hiçbir mutation gameplay etkisi taşımaz.
- Geri dönüş: gameplay etkisi eklenirse ekonomi/denge incelemesi zorunlu; inceleme olmadan katalogda `gameplayEffect` benzeri alan açılamaz.

## ADR-003 — Rig: R15 + HumanoidDescription; yıkıcı olmayan görsel katman
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Bağlam: 03 §D5. MeshPart replacement kırılganlığı vs üretim gücü.
- Sonuç: 0.1-0.5'te body part replacement yasak; FullForm placeholder tekniği shell+şeffaflık.
- Açık alt karar (ADR-003-R1, 0.6 başı): FullForm final tekniği.
- Geri dönüş: R15 katman tekniği 0.2 testlerinde animasyon bozarsa alternatif (yalnız accessory + scale) daraltması.
- **MRNG-004 Doğrulama Notu (2026-07-20):** Solo Play testinde rig **R15 teyit edildi** (`Humanoid.RigType = Enum.HumanoidRigType.R15`; karakter 16 BasePart — R15 anatomisiyle tutarlı). V-1 varsayımı kapandı. Respawn davranışı: `Players.CharacterAutoLoads=true`, `Players.RespawnTime=3.0` (varsayılan); Health=0 sonrası yeni Character instance'ı ~3.45 sn'de sorunsuz R15 olarak yeniden doğdu (eski≠yeni instance; HumanoidRootPart mevcut; Health=100; konsolda 0 hata). 0.2 EquipService için çıkarım: respawn'da equip reapply `CharacterAdded` üzerinden kurulmalı ve idempotent olmalı (yeni Character tamamen taze instance geliyor); R-04 erken sinyali YOK.

## ADR-004 — Persistence: ProfileStore (vendorlanmış)
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı; kütüphane kesinleşmesi 0.2 başı, MRNG-020)
- Seçenekler: ProfileStore / özel wrapper. Analiz: 03 §D7.
- Neden: session locking + kanıtlanmış üretim geçmişi; özel wrapper'ın edge-case maliyeti 0.2 bütçesini aşar. Lisans: MIT. Lock-in düşük (düz tablo şema).
- Geri dönüş: kütüphane bakımsız kalırsa şema taşınarak wrapper yazılır (veri formatı bağımsız).

## ADR-005 — RNG: tamsayı weight, katman-önce-seçim, sabit modifier zinciri
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Analiz: 03 §D8. Gösterilen odds = gerçek odds ilkesinin yapısal güvencesi: UI ve seçim aynı fonksiyon ailesinden.
- Geri dönüş: yok (etik ilke); yalnızca zincire yeni halka eklenmesi ADR gerektirir.

## ADR-006 — Framework kullanılmaması (Knit vb. yok)
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Neden: ölçek küçük; açık `init/start` sıralaması hata ayıklamada üstün; bağımlılık riski sıfır.
- Geri dönüş: servis sayısı >15 ve yaşam döngüsü karmaşası kanıtlanırsa yeniden değerlendirme.

## ADR-007 — Trading/gifting 0.x kapsamı dışı
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Neden: dupe/dolandırıcılık yüzeyi (T-08) alpha öncesi taşınamaz; ekonomi önce tek-oyuncu döngüsünde kanıtlanmalı.
- Geri dönüş: post-launch, ayrı threat model + escrow tasarımıyla YENİ ADR.

## ADR-008 — Monetization: teknik temel 0.5, ürün oluşturma yalnız kullanıcı talimatıyla
- Tarih: 2026-07-20 · Durum: İPTAL — yerine ADR-011 (S-4 kullanıcı kararı, 2026-07-20)
- İlkeler: 02 §C6 (kalıcı luck satışı RED dahil) — bu ilkeler S-4 ile GEÇERSİZ kılındı.
- Korunan kısım: "ürün oluşturma yalnız kullanıcı talimatıyla" kuralı ADR-011'de devam eder.

## ADR-009 — Sürüm disiplini: 0.1-0.5 teknik / 0.6 presentation; görsel agent kilidi
- Tarih: 2026-07-20 · Durum: KABUL (kullanıcı talimatının doğrudan kaydı)
- Sonuç: CLAUDE.md'de zorunlu kural; hook freeze 0.5 çıkış kriteri; 0.6'ya severity high/critical borç taşınamaz.

## ADR-010 — Analytics: yerleşik AnalyticsService, üçüncü taraf HTTP yok (0.x)
- Tarih: 2026-07-20 · Durum: KABUL (2026-07-20 genel plan onayı)
- Neden: HttpEnabled kapalı kalabilir; privacy yüzeyi dar; kurulum maliyeti sıfır. Analiz: 03 §D10.
- Geri dönüş: panel yetersizliği kanıtlanırsa post-launch değerlendirme.

## ADR-011 — Monetization modeli: P2W'ye açık, kalıcı Luck satışı ONAYLI, config-driven değerler
- Tarih: 2026-07-20 · Durum: KABUL (S-4 kullanıcı kararı — ADR-008'in yerine geçer)
- Bağlam: Kullanıcı, 02 §C6'daki "kalıcı luck satışı RED" ve "potion tavanı ×2" ilkelerini geçersiz kıldı.
- Karar:
  - Oyun pay-to-win / pay-to-progress unsurları içerebilir. Kalıcı Luck avantajı satışı ONAYLI.
  - Desteklenmesi gereken ürün contract'ları (0.5 teknik temeli genişletilebilir hazırlanır): Permanent Luck Gamepass, Roll Speed Gamepass, Storage Gamepass, Auto Roll Gamepass, Premium Pass, Seasonal Pass, Temporary Boost Products (Luck potion/boost), Currency Products (premium para birimi), Starter Bundle, Limited-Time Products, özel kozmetikler, title/aura/sosyal prestij ödülleri, pass içi kalıcı+geçici progression ödülleri.
  - **Değerler şimdi belirlenmez ve gameplay koduna HARDCODE EDİLMEZ**; ayrı economy/monetization config dosyalarından yönetilir.
  - **Luck hesaplama contract'ı** açıkça tanımlanmalıdır: Base Luck, Progression Luck, Permanent Gamepass Luck, Temporary Boost Luck, Premium Pass Luck, Event Luck, Pity etkisi, stack sırası, toplama/çarpma kuralları, soft/hard cap (varsa), server tarafındaki nihai Luck hesaplama fonksiyonu. Luck avantajları birbiriyle KURALLI biçimde stack olur.
  - **Güvenlik:** nihai roll sonucu tamamen server-authoritative; client Luck değerini, satın alma sahipliğini, roll sonucunu veya ödülü belirleyemez. Gamepass sahipliği server'da doğrulanır. Developer Product işlemleri idempotent; ProcessReceipt replay'de ikinci kez ödül vermez; receipt geçmişi güvenli/kalıcı tutulur — güvensiz LRU budamasıyla eski receipt yeniden kullanılabilir hâle GELEMEZ.
  - Premium/sezonluk pass tam içeriği sonra kararlaştırılır; şimdilik mimari, veri modeli, ödül claim güvenliği ve genişletilebilir contract hazırlanır.
  - Korunan kural (ADR-008'den): GamePass/Developer Product OLUŞTURMA yalnız açık kullanıcı talimatıyla.
- Etki: 02 §C6 bu ADR ile revize edilmiş sayılır; MRNG-051 ürün tablosu bu contract listesine göre yazılır.
- Geri dönüş: ürün listesi genişletilebilir; ilke değişikliği yine kullanıcı kararı + ADR ister.

## ADR-012 — Publish planı: MRNG-001/002 sonrası geliştirme amaçlı publish; public release YOK
- Tarih: 2026-07-20 · Durum: KABUL (S-1 kullanıcı kararı)
- Karar: Önce MRNG-001 (git/GitHub) ve MRNG-002 (build/deploy) tamamlanır. Git deposu, ilk güvenli commit, place yedeği ve doğrulanmış deploy akışı kurulmadan gameplay implementasyonuna BAŞLANMAZ. Bu ön koşullar tamamlandıktan sonra oyun, geliştirme + MarketplaceService + DataStore testleri amacıyla publish EDİLEBİLİR (kullanıcının ayrı publish talimatıyla). Public release yapılmaz.
- Etki: CLAUDE.md publish yasağı "geliştirme amaçlı publish, kullanıcı talimatıyla" istisnasını içerir; 0.2 DataStore işleri publish sonrası açılır.

## ADR-013 — GitHub: `MutationRNG`, private
- Tarih: 2026-07-20 · Durum: KABUL (S-6 kullanıcı kararı)
- Karar: Repository adı `MutationRNG`, görünürlük private. Branch stratejisi: `main` tek kalıcı branch (solo geliştirme); sürüm kapıları ve task tamamlarında commit; riskli/deneysel işler kısa ömürlü `feature/mrng-xxx` branch'lerinde yapılıp `main`'e merge edilir. Rollback: git revert + son sürüm place kopyası. Detay: `docs/GIT_WORKFLOW.md`.

## ADR-014 — NotebookLM: uzun vadeli planlama hafızası + kanonik handoff belgesi
- Tarih: 2026-07-20 · Durum: REVİZE — yerine ADR-015 (aynı gün ikinci kullanıcı talimatı)
- Korunan kısımlar (ADR-015'te devam eder): NotebookLM'e ham repo dump/kod tabanı/sohbet geçmişi yüklenmez; NotebookLM planning belgeleri + açık kullanıcı kararlarının ÜSTÜNE geçemez, yeni kapsam icat edemez, 0.6 sınırlarını değiştiremez.
- Geçersiz kılınan kısım: "handoff-merkezli" okuma sırası (her task başında CURRENT_HANDOFF.md okunması).

## ADR-015 — Stateless task executor mimarisi: NotebookLM ana hafıza, execution packet akışı
- Tarih: 2026-07-20 · Durum: REVİZE — yerine ADR-016 (aynı gün üçüncü kullanıcı talimatı; çekirdek akış korunur, roller ve doğrulama netleştirilir)
- Roller: **NotebookLM** = projenin ana/kalıcı planlama hafızası (planlar, kararlar, riskler, contract'lar, tamamlanan task raporları, sürüm durumu). **Claude** = mümkün olduğunca stateless task executor; yalnızca mevcut task'ın self-contained **execution packet**'ını uygular. **Completion report** = write-only devir çıktısı; Claude'un sonraki task'ta geri okuyacağı dosya DEĞİLDİR.
- Task başlangıç akışı: her yeni task/sürüm başında önce NotebookLM'e danışılır ("[TASK] tamamlandı. Sıradaki task'ı belirle ve yalnızca o task için self-contained execution packet üret."). Packet 20 bölümlü şablona uyar (Task ID, ad, amaç, neden şimdi, ön koşullar, kapsam, kapsam dışı, dosyalar, okunacak kod dosyaları, mimari/veri/networking-security contract'ları, sıralı adımlar, test planı, playtest planı, kabul kriterleri, failure/rollback, aktif riskler, yasaklar, geri bildirilecekler).
- Okuma sınırı: task başında CURRENT_HANDOFF.md, eski completion report'lar, tamamlanmış sürüm planları, tüm docs/planning, tüm repo geçmişi, eski sohbetler, risk register'ın/validation'ın tamamı OKUNMAZ. Okunabilir: execution packet; packet'ta belirtilen kod dosyaları; değiştirilecek modüller + doğrudan bağımlılıkları; ilgili config/test dosyaları; hata çözümü için zorunlu sınırlı ek dosyalar; CLAUDE.md'nin yalnızca ilgili bölümü. Eksik bilgi → repo/plan taraması DEĞİL, NotebookLM'e tek hedefli soru ("[TASK] packet'inde X contract'ı eksik. Yalnızca bu contract'ın güncel ve bağlayıcı hâlini ver.").
- Hafıza davranışı: her task temiz oturum gibi ele alınır; önceki oturum hafızasına/"geçen sefer"e güvenilmez. Mevcut kod tabanı gerçek durumu doğrulamak için okunabilir; NotebookLM'in söylediği dosya/contract gerçek kodla uyuşmuyorsa uygulama durdurulmadan önce uyuşmazlık raporlanır ve NotebookLM'e hedefli doğrulama sorusu sorulur.
- Completion report: her task sonunda `docs/handoffs/MRNG-XXX_COMPLETION.md` (20 alanlı şablon: kapsam, dosyalar, mimari/contract değişiklikleri, test/playtest, başarısız kontroller, bug'lar, riskler, ertelenenler, commit/build/deploy, senkron durumu, kabul kriterleri tek tek, NotebookLM kısa güncellemesi, sonraki task için gerçek durum değişiklikleri). NotebookLM'e kaynak olarak eklenir/güncellenir. `CURRENT_HANDOFF.md` yalnızca NotebookLM ingestion index'i + güncel task durum göstergesidir; zorunlu başlangıç okuması DEĞİLDİR.
- NotebookLM güncelleme akışı: task sonrası "[TASK] tamamlandı. Completion report'u ve güncel repository durumunu kaynaklarına işle. Kabul kriterlerini doğrula. Eksik/çelişen madde varsa belirt. Tamamsa sıradaki task için self-contained execution packet hazırla."
- Token kuralları: task başına tek execution packet; packet yeterliyse ikinci soru yok; eksikse tek hedefli soru; packet yeniden özetlenmez/uzun plan dosyasına dönüştürülmez; tamamlanmış task'lar yeniden analiz edilmez.
- Güvenlik istisnası: DataStore schema/migration, ProcessReceipt/idempotency, Remote güvenlik contract'ı, save/load ve session locking, source-of-truth/deploy güvenliği, veri kaybı riski, rollback prosedürü konularında packet özeti yetersizse YALNIZCA ilgili kanonik contract dosyasının gerekli bölümü okunabilir — toplu belge taraması yine yasaktır.

## ADR-016 — Stateless executor v2: repository = teknik gerçeklik kaynağı; PROJECT_STATE.json; atomik task + base-commit doğrulaması
- Tarih: 2026-07-20 · Durum: **REVİZE — yerine ADR-017 geçer** (kullanıcı talimatının doğrudan kaydı; ADR-015'in yerine geçer — yalnız NotebookLM/hafıza/task aktarımı/durum doğrulama modelini değiştirir; S-1/S-2/S-4/S-6 kararları ve MRNG-001/002 kapsamı geçerli). Aşağıdaki madde başlıkları (22/27 alanlı packet/report şablonu, her task sonunda otomatik-DUR, task başında tam okuma sınırı) ADR-017 ile geçersiz kılınmıştır; yalnız tarihsel kayıt olarak tutulur — okuma bütçesi kapsamı dışındadır.
- **Roller (bağlayıcı):** NotebookLM = "sırada ne yapılacak?" sorusunu cevaplayan ana planlama hafızası. Repository + commit geçmişi + build/test sonuçları = "gerçekte ne var?" sorusunun TEK gerçeklik kaynağı — NotebookLM repo'nun gerçek durumunun yerine geçemez. Claude = NotebookLM'in atomik task paketini repo üzerinde uygulayan stateless executor. Completion report = NotebookLM aktarımı + audit kaydı. `docs/state/PROJECT_STATE.json` = repo↔NotebookLM arası minimum makine-okunur durum göstergesi (geçmiş anlatmaz; her task sonunda güncellenir; kısa tutulur).
- **State commit alanı semantiği (2026-07-20 düzeltmesi):** PROJECT_STATE.json'daki alan `stateBasedOnCommit`'tir — state dosyasının hazırlanmasından HEMEN ÖNCE doğrulanan commit'i gösterir; commit-sonrası HEAD'i takip etmeye çalışmaz (aksi kendine referans problemi üretir: hash'i yazan commit HEAD'i yeniden değiştirir). Gerçek güncel HEAD her zaman `git rev-parse HEAD` ile alınır (`repositoryHeadSource` alanı bunu açıkça belirtir). **Packet base commit doğrulamasında Git çıktısı bağlayıcıdır; PROJECT_STATE.json yalnızca yardımcı tutarlılık kontrolüdür** ve teknik gerçekliğin güncel kaynağı olarak KULLANILMAZ.
- **Handoff:** CURRENT_HANDOFF.md silinmez ama zorunlu başlangıç kaynağı DEĞİLDİR; yalnız insan-okur indeks/kurtarma özeti; sürekli büyüyen hafıza dosyasına dönüştürülmez. Task başında CURRENT_HANDOFF, eski completion report'lar, tamamlanmış sürüm planları, tüm docs/planning, tüm risk register/validation, eski sohbetler OKUNMAZ.
- **Task granülerliği:** NotebookLM asla "0.2'nin tamamını uygula" gibi büyük paket veremez; her sürüm atomik MRNG task'larına bölünür (tek ana amaç, sınırlı dosya/sistem, bağımsız test edilebilir, tek completion report, geri alınabilir). Çok sistemli paket gelirse NotebookLM'den bölmesi istenir.
- **Task başlangıcı:** NotebookLM'den yalnız sıradaki atomik task için 22 alanlı execution packet alınır (ID, ad, hedef sürüm, amaç, kapsam, kapsam dışı, ön koşullar, **dayandığı base commit hash**, okunacak kod dosyaları, oluşturulacak/değiştirilecek dosyalar, doğrudan bağımlılıklar, korunacak contract'lar, gerekiyorsa kanonik contract belge yolları, sıralı adımlar, güvenlik kontrolleri, test planı, playtest planı, kabul kriterleri, rollback koşulları, aktif riskler, yasaklar, geri aktarılacaklar).
- **Repository doğrulaması (implementasyon öncesi zorunlu, düşük maliyetli):** (1) packet base commit ↔ repo HEAD; (2) packet'taki dosyaların varlığı; (3) PROJECT_STATE.json ↔ repo temel uyumu; (4) build/test altyapısı varsa preflight; (5) working tree'de task-dışı commitlenmemiş değişiklik kontrolü; (6) task için önemliyse Studio↔repo senkron doğrulaması. Uyuşmazlıkta körlemesine devam edilmez: kısa rapor + NotebookLM'e hedefli soru ("Packet commit X'e dayanıyor, HEAD Y. Yalnızca bu fark nedeniyle güncellenmesi gereken maddeleri ver.").
- **Okuma sınırı:** packet + packet'ta belirtilen dosyalar + değiştirilecek dosyaların doğrudan bağımlılıkları + ilgili config/test dosyaları + hata çözümü için zorunlu sınırlı dosyalar + PROJECT_STATE.json + CLAUDE.md'nin ilgili bölümü + güvenlik istisnası kanonik contract'ı. "Belki lazım olur" taraması yasak; eksikte tek hedefli NotebookLM sorusu.
- **Güvenlik/veri bütünlüğü istisnası:** DataStore schema, data migration, profile session locking, save/load contract, ProcessReceipt, DevProduct idempotency, receipt replay koruması, gamepass sahiplik doğrulaması, Remote güvenliği, server-authoritative RNG, source-of-truth, build/deploy güvenliği, rollback, veri kaybı riski — bu alanlara dokunan task'ta packet ilgili kanonik contract dosyasının TAM YOLUNU belirtmelidir; Claude yalnız o dosyanın ilgili bölümünü okur. Çelişki önceliği: (1) açık kullanıcı kararı → (2) kanonik contract → (3) repo'da doğrulanan mevcut teknik durum → (4) NotebookLM packet.
- **Akış sırası:** packet al → base commit/HEAD doğrula → preflight → yalnız ilgili dosyaları oku → uygula → statik kontroller → otomatik testler → gerekliyse playtest → kabul kriterlerini tek tek doğrula → build → gerekiyorsa deploy doğrula → PROJECT_STATE.json güncelle → completion report → commit → NotebookLM güncelleme metni → DUR (sıradaki task'a otomatik geçilmez).
- **Completion report:** `docs/handoffs/MRNG-XXX_COMPLETION.md`, 27 alanlı (ID, ad, base commit, final commit, kapsam, kapsam dışı, oluşturulan/değiştirilen/silinen dosyalar, mimari kararlar, contract değişiklikleri, çalıştırılan komutlar, preflight, test, playtest, build, deploy, başarısız kontroller, bug'lar, riskler, ertelenenler, Studio senkron, publish durumu, DataStore yazma durumu, kabul kriterleri tek tek PASS/FAIL, PROJECT_STATE güncelleme özeti, NotebookLM kısa gerçek durum güncellemesi). Sonraki task'ta zorunlu okunmaz.
- **NotebookLM güncellemesi:** yalnız "tamamlandı" beyanı DEĞİL; base/final commit, kabul kriterleri PASS/FAIL listesi, build/test/playtest/deploy/Studio senkron sonuçları aktarılır; completion report + güncel PROJECT_STATE.json kaynaklara işlenir; çelişki varsa NotebookLM belirtir; sıradaki atomik task'ın kimliği belirlenir ama kullanıcı onayı olmadan implementasyon başlamaz.
- **Tek nokta arızası:** NotebookLM erişilemezse yeni task planı icat edilmez, belgeler taranıp otomatik devam edilmez; mevcut task bitmişse durulur ve erişim problemi raporlanır; yalnız açık kullanıcı yetkisiyle kanonik planning belgesinden sıradaki task çıkarılabilir. Repo + completion report'lar + PROJECT_STATE.json yerel kurtarma kaydıdır (NotebookLM tek yedek değildir).
- **Token kuralları:** ADR-015'tekiler + önceki completion report'lar tekrar okunmaz; NotebookLM'e repo dump gönderilmez; aynı bilgi birden fazla handoff belgesine yazılmaz; task başına tek büyük packet.

## ADR-017 — Token-minimum lean executor: sürüm-içi otomatik ilerleme, minimum CURRENT_STATE.json, arşiv okuma yasağı
- Tarih: 2026-07-20 · Durum: KABUL (kullanıcı talimatının doğrudan kaydı; ADR-016'nın yerine geçer — yalnız hafıza/okuma/görev-aktarım modelini değiştirir; ADR-001..014 teknik/mimari/kapsam kararları, S-1/S-2/S-4/S-6 ve Onay Kapıları AYNEN geçerli)
- **Gerekçe:** ADR-016'daki "her task = temiz oturum, task başında tam okuma sınırı + 22 alanlı packet + 27 alanlı completion report + her task sonunda otomatik DUR" modeli, küçük teknik görevlerde bile büyük sabit token maliyeti üretiyordu. Bu ADR, teknik gerçeklik kaynağı ve NotebookLM'in rolünü DEĞİŞTİRMEDEN, oturum başına okunan/yazılan belge hacmini minimize eder.
- **Roller (değişmedi):** NotebookLM = ürün planı/sürüm kapsamı/geçmiş kararlar/QA sonuçları hafızası. Repository + commit geçmişi + test/build çıktısı = teknik gerçekliğin TEK kaynağı.
- **Minimum state dosyası:** `docs/state/CURRENT_STATE.json`, 20-40 satır, alanlar: `productVersion, currentObjective, activeTask, completedInCurrentVersion, criticalDecisions, requiredApprovals, blockers, lastVerifiedCommit, nextAction, notebookLastSyncedAt`. Geçmiş rapor/log içermez. `docs/state/PROJECT_STATE.json` ARŞİV (dosyada `_status` alanıyla işaretli).
- **Okuma bütçesi:** Oturum başına yalnız CURRENT_STATE.json + NotebookLM'in güncel sürüm talimatı + değiştirilecek kod + doğrudan bağımlılıkları + gerekli test/deploy çıktısı okunur. Varsayılan olarak OKUNMAZ: `docs/planning/*` (tamamı), `docs/handoffs/CURRENT_HANDOFF.md`, tüm `*_COMPLETION.md`, ADR arşivinin tamamı (yalnız somut çelişki için ilgili tek ADR açılır). İstisna: kullanıcının açık isteği veya çözülmesi gereken somut bir çelişki. Kod için "asla okuma" yok — değiştirilecek dosya/bağımlılık/test her zaman okunur.
- **Görev granülerliği:** Kullanıcıdan atomik bölme istenmez; sürüm kapsamını Claude kendi içinde böler. Sabit alan sayılı execution packet/completion report şablonu zorunlu değildir.
- **Otomatik ilerleme:** Sürüm içi teknik görevler arasında otomatik geçilir; her görev sonunda durup onay beklenmez veya uzun rapor yazılmaz — yalnız CURRENT_STATE.json güncellenir.
- **Durma noktaları (yalnız):** publish onayı, gerçek DataStore yazımı, force-push/geri alınamaz işlem, gerçek teknik blokaj, sürüm sonu QA.
- **Sürüm sonu:** Tek kısa consolide completion özeti (`docs/handoffs/0.X_COMPLETION.md`) + kısa QA + NotebookLM'e ÖZETLENMİŞ QA sonucu (ham konuşma geçmişi değil) + sıradaki sürüm kapsamı talebi. Sürüm geçişi yine kullanıcı onayı ister.
- **Güvenlik istisnası (değişmedi):** DataStore schema/migration/session locking/save-load/ProcessReceipt/idempotency/replay/gamepass doğrulama/Remote güvenliği/server-RNG/source-of-truth/deploy/rollback/veri kaybı konularında ilgili kanonik contract'ın yalnız ilgili bölümü okunur; bu maddelerde token tasarrufu gerekçesiyle kısayol YASAK.
- **NotebookLM erişilemezse:** plan icat edilmez, arşiv taranıp devam edilmez; dur ve raporla.
- **Arşiv statüsü:** `docs/planning/*`, `docs/handoffs/CURRENT_HANDOFF.md`, tüm `*_COMPLETION.md`, eski `PROJECT_STATE.json` — silinmedi, varsayılan okuma kapsamı dışında.

## ADR-018 — Subagent kullanımı commit mesajında kayıt altına alınır
- Tarih: 2026-08-01 · Durum: KABUL (kullanıcı talimatının doğrudan kaydı; ADR-001..017'ye ek, hiçbirini değiştirmez)
- **Gerekçe:** 0.6'nın son 3 kombine kapısı (3/5, 4/5, 5/5) denetlendiğinde hangi subagent'ların (varsa) çağrıldığı git geçmişinden ve `docs/handoffs/`'tan doğrulanamadı — commit mesajları ve completion özetleri agent adı içermiyordu. Delegasyon kararlarının (hangi işin bir subagent'a mı yoksa doğrudan mı yapıldığının) etkisi bu yüzden ölçülemedi.
- **Kural:** Bir subagent'ın çıktısını içeren her commit'in gövdesine `agents: <isim>` (birden fazlaysa virgülle ayrılmış) satırı eklenir; hiçbir subagent kullanılmadıysa `agents: none` yazılır. Satır, `Co-Authored-By:` trailer'ından önce yer alır.
- **Kapsam:** Yalnız ileriye dönük — geçmiş commit'ler geriye dönük değiştirilmez/amend edilmez.
