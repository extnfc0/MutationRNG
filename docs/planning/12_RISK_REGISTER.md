# 12 — Risk Register

Tarih: 2026-07-20
Olasılık/Etki: D/O/Y. Severity = Olasılık×Etki değerlendirmesi (Low/Med/High/Critical). Owner role: bu aşamada tümü "ana Claude + kullanıcı"; agent uyarlamaları sonrası dağıtılır.

| ID | Risk | Kategori | Ol. | Etki | Sev. | Erken uyarı sinyali | Önleme | Contingency | Kapatma sürümü |
|---|---|---|---|---|---|---|---|---|---|
| R-01 | "Sol's RNG klonu" algısı | Ürün | Y | Y | **High** | Alpha geri bildiriminde "aynısı" yorumları | Hibrit slot/form kimliği (ADR-002), karakter-üstü dönüşüm fantezisi, 0.6'da özgün art direction | Kimlik farklılaştırma sprint'i (zone temaları, FullForm sahneleme) | 0.6 + alpha |
| R-02 | Yetersiz aktif gameplay ("AFK ekranı") | Ürün | O | Y | **High** | 0.3 testlerinde oturumun %80'i tek ekranda | Zone'lar, collection, sosyal alan, daily objective (C2/C3) | Aktivite katmanı ADR'ı (etkileşimli roll bölgeleri); combat EKLENMEZ | 0.4 |
| R-03 | Mutation içerik üretim maliyeti sürdürülemez | İçerik | O | Y | **High** | 0.6'da mutation başına asset süresi hedefin katı | Slot modeli (küçük asset'ler), data-driven katalog, placeholder disiplini | Katalog daraltma (az ama kaliteli), FullForm sayısını sınırlama | 0.6 |
| R-04 | Avatar/rig uyumluluk kırılması (respawn, animasyon, layered clothing) | Teknik | O | O | **Med** | 0.2 respawn testlerinde görsel bozulma | ADR-003 yıkıcı olmayan katman; idempotent uygulama; scale bandı | Teknik daraltma (yalnız accessory) | 0.2 |
| R-05 | Oyuncu veri kaybı | Teknik | D | Y | **High** | `data_load_result` hataları; alpha şikâyeti | ProfileStore + session lock + read-only mod + karantina (D7); §5 test paketi | Karantina anahtarından manuel kurtarma prosedürü | 0.2 |
| R-06 | Exploit kaynaklı ekonomi bozulması | Güvenlik | O | Y | **High** | Anormal Shards deltası, `remote_abuse` artışı | D6 server authority, threat model takvimi, audit log | FeatureFlag ile sistem kapatma + audit'ten oyuncu bazlı düzeltme | 0.5 |
| R-07 | Mobile performans hedefinin tutmaması | Teknik | O | Y | **High** | 0.4 PerfProbe kırmızıları | 05 bütçeleri + LOD + instance tavanları; mobile-first test | Bütçe sıkılaştırma; görsel karmaşıklık tavanının 0.6'ya bildirimi | 0.4-0.5 |
| R-08 | Reveal süresinin oyuncuyu yorması | Ürün | O | O | **Med** | Testte reveal atlanma oranı yüksek | Kısa temel reveal + atlama hakkı (C4); quick-roll konforu | Reveal sürelerinin Config'ten kısaltılması | 0.5 (kanca), 0.6 (final) |
| R-09 | Monetization backlash (odds satışı algısı) | Ürün | O | Y | **High** | Topluluk tepki sinyalleri | C6 ilkeleri: kalıcı luck RED, şeffaf oranlar, potion tavanı | İlgili ürünün geri çekilmesi (flag) | 0.5 ilkeler, canlıda izleme |
| R-10 | Trading dupe/dolandırıcılık | Güvenlik | — | — | kapalı | — | Trading 0.x'te YOK (ADR-007) | Eklenirse ayrı threat model | — |
| R-11 | Scope creep (her güzel fikrin roadmap'e girmesi) | Süreç | Y | O | **High** | Backlog'a ADR'sız task eklenmesi | C3 karar tablosu; plan değişikliği = decision log zorunluluğu (CLAUDE.md) | Sürüm kapısında scope denetimi (bölüm 6 kriterleri) | Sürekli |
| R-12 | AI üretimi kodun test edilmeden kabulü | Süreç | O | Y | **High** | "Çalışıyor" iddiasının kanıtsız geçmesi | CLAUDE.md kanıt kuralı; blocker testler; luau-reviewer denetimi | Kanıtsız merge'ün geri alınması | Sürekli |
| R-13 | 0.6'ya teknik borç sarkması | Süreç | O | Y | **High** | 0.5 borç listesinde high/critical kalem | 0.5'in varlık amacı; hook freeze kapısı; ADR-009 | 0.6 başlatılmaz; 0.5x yaması açılır | 0.5 |
| R-14 | Tek kopya binary place → geri dönülemez kayıp | Operasyon | O | Y | **High** | — (şu an aktif risk) | Git + `builds/` sürüm kopyaları (MRNG-001, onay sonrası derhal) | Studio yerel geçmişi/Save As kopyaları | 0.1 |
| R-15 | MCP deploy akışının güvenilmezliği (src↔Studio kayması) | Teknik | O | O | **Med** | Eşitlik doğrulama komutunda fark | MRNG-002 gidiş-dönüş doğrulaması; Studio'da elle edit yasağı | Rojo'ya erken geçiş (ADR-001 geri dönüşü) | 0.1 |
| R-16 | Agentların eski MCP varsayımlarıyla yanlış üretim | Süreç | Y | O | **High** | Agent çıktısında `run_code`/claudeblox yolu | AGENT_AUDIT kararları; uyarlanmamış agent'a implementasyon verilmemesi (V-8) | Çıktının reddi + uyarlama task'ının önceliklendirilmesi | Uyarlamalar bitene dek |
| R-17 | Publish gecikmesinin 0.2'yi bloklaması | Operasyon | O | O | **Med** | 0.1 DoD yaklaşırken S-1 kararsız | S-1'in erken gündemlenmesi | 0.2 işlerinin mock-DataStore ile sınırlı ilerletilmesi (riskli, tercih edilmez) | 0.1 kapısı |
