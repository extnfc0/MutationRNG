# 02 — Oyun Tasarım Temeli (Mutation RNG)

Tarih: 2026-07-20
Statü: ÖNERİ — kullanıcı onayı bekliyor. C1'deki model kararı oyun kimliğini belirlediği için kullanıcı onayı gereken sorular `11_OPEN_QUESTIONS_AND_ASSUMPTIONS.md`'de işaretlendi.

## C1. Core Fantasy

**Karar (öneri): Hibrit slot modeli — "vücut bölgesi mutasyonları + nadir tam formlar".**

Oyuncu bir **Mutasyon** rollar. Her mutasyon bir **body slot**'a aittir:

| Slot | Örnek placeholder içerik |
|---|---|
| `Head` | Üçüncü göz, boynuz çifti, kristal kafatası |
| `Torso` | Kabuk zırh, biyolüminesan damarlar |
| `Arms` | Pençeler, yılan kollar |
| `Legs` | Sırtlan bacakları, duman bacaklar |
| `Aura` | Vücudu saran partikül/ışıma katmanı |
| `FullForm` | Tüm slotları geçersiz kılan tam dönüşüm (yalnızca en nadir katmanlar) |

Değerlendirilen alternatifler ve neden seçilmedikleri:
- **Salt aura** (Sol's RNG modeli): en ucuz üretim, ama "klon" algısı riskini maksimize eder ve "mutasyon" fantezisini karşılamaz. RED.
- **Salt tam form**: en güçlü fantezi, ama her mutasyon tam karakter seti gerektirir → içerik üretim maliyeti sürdürülemez (bkz. Risk R-03). RED.
- **Hibrit**: slot mutasyonları ucuz üretilir (accessory/parça/partikül), kombinlenebilir (5 slot × N mutasyon = kombinatoryal çeşitlilik, oyuncu kimliği), FullForm en nadir katmanlara saklanarak "jackpot" anı üretir. KABUL.

**Nadirlik ne verir?** Yalnızca **kozmetik + koleksiyon + sosyal statü**. Mutasyonlar oyunsal güç (hız, hasar, kazanç) VERMEZ. Güç ilerlemesi ayrı eksendedir: Luck / Roll Speed / Storage yükseltmeleri para birimiyle alınır. Gerekçe: (a) pay-to-win ve balance sarmalından tamamen çıkılır, (b) nadir item'ın değeri güç metasıyla eskimez, (c) monetization kozmetik/kolaylık tarafında etik kalır.

## C2. Core Loop

**30 saniye:** Roll butonuna bas → kısa reveal → sonuç: yeni mi, duplicate mi? → envantere ekle / otomatik salvage → tekrar roll. Her roll küçük miktar **Shards** (para birimi) da üretir (duplicate → daha çok Shards).

**5 dakika:** Biriken Shards ile ilk Luck/Roll Speed yükseltmesi → Collection Index'te yeni girişler → bir mutasyonu equip edip karakterde görme → spawn plazasında diğer oyuncuların formlarını inceleme.

**20 dakika:** Bölge (zone) değiştirme — her zone farklı mutation pool'u sunar → hedefli koleksiyon ("bu zone'un 12 mutasyonundan 9'u var") → set tamamlama bonusu → server'a duyurulan ilk nadir roll anı.

**Günlük dönüş:** Günlük objective (ör. "20 roll yap", "1 Rare salvage et") → event/limited mutasyon penceresi → koleksiyon ilerlemesini sürdürme → arkadaşların yeni formlarını görme.

**FTUE (ilk 90 saniye):** Spawn → tek zorunlu adım: parlayan Roll alanına yürü → ilk roll ücretsiz ve garantili Uncommon (kötü ilk izlenim engellenir; bu garantinin odds ekranında "ilk roll garantisi" olarak açıkça yazılması zorunlu) → reveal → otomatik equip önerisi → UI kilitleri açılır. Tutorial metin duvarı YOK.

**Session objective:** günlük görevler + "bir sonraki yükseltmeye X Shards" göstergesi + collection yüzdesi. Çıkış-geri dönüş nedeni: günlük görev sıfırlanması, event penceresi, arkadaş kıyası.

## C3. Meta Progression Kararları

| Sistem | Karar | Gerekçe |
|---|---|---|
| Luck progression | **EKLE (0.3)** | Ana para sink'i; RNG oyununun temel ilerleme ekseni |
| Roll speed | **EKLE (0.3)** | İkinci sink; AFK hissini azaltır |
| Storage (envanter kapasitesi) | **EKLE (0.2 temel, 0.3 yükseltme)** | Envanter baskısı → salvage kararı → ekonomi döngüsü |
| Collection index | **EKLE (0.3)** | Uzun vadeli hedef; tamamlama psikolojisi |
| Set completion bonusu | **EKLE (0.4, hafif)** | Slot modelinin doğal uzantısı; bonus kozmetik/başlık, güç değil |
| Zone/biome pool | **EKLE (0.4, 2 zone)** | Hedefli koleksiyon + keşif; harita gereksinimi placeholder düzeyde |
| Daily/weekly objective | **EKLE (0.4)** | Retention için düşük maliyet/yüksek etki |
| Server-wide rare announcement | **EKLE (0.3)** | Sosyal/viral çekirdek; ucuz |
| Titles/badges | **EKLE (0.4, minimal)** | Collection ödül katmanı |
| Salvage/crafting | **Salvage EKLE (0.2-0.3); crafting SONRAYA** | Salvage ekonomi için zorunlu; crafting scope şişirir |
| Pity/protection | **EKLE (0.5)** | Katalog desteği 0.1'den itibaren alanda; matematik ve UI 0.5'te (bkz. C4) |
| Mutation mastery | **SONRAYA (post-launch)** | Core loop'a katkısı kanıtlanmadan derinlik borcu |
| Quest (görev zinciri) | **SONRAYA** | Daily objective yeterli; anlatı içeriği pahalı |
| Boss / active combat gameplay | **EKLEME (0.x kapsamında)** | Tür dışı scope patlaması; "AFK ekranı olmama" hedefi zone/sosyal/koleksiyon aktiviteleriyle karşılanıyor |
| Trading | **EKLEME (0.x); post-launch ayrı karar** | Dupe/dolandırıcılık yüzeyi ve ekonomi riski alpha öncesi taşınamaz (Risk R-10) |
| Leaderboards | **EKLE (0.4, tek tablo: koleksiyon puanı)** | Ucuz sosyal rekabet; global değil OrderedDataStore ile |
| Limited/event mutations | **Altyapı 0.1 katalog alanlarında, ilk event post-launch** | Alan maliyeti sıfır; içerik operasyonu erken açılmaz |

## C4. RNG Etiği ve Şeffaflık

- **Gösterilen odds = gerçek odds. İstisnasız.** Tek kaynak: `MutationCatalog` + `RNGEngine.getEffectiveOdds()`. UI ayrı bir odds tablosu TUTMAZ; aynı fonksiyondan okur (uyuşmazlık yapısal olarak imkânsızlaşır).
- **Effective chance gösterimi:** Odds ekranı her katman için `temel 1/N` ve oyuncunun Luck'ı uygulandıktan sonraki `şu an 1/M` değerini birlikte gösterir. Zone pool'u aktifse ekran o zone'un pool'unu gösterir.
- **Pity açıklaması:** Pity v1 (0.5) basit ve açık olacak: "X roll boyunca Epic+ çıkmazsa bir sonraki roll garantili Epic+." Gizli pity, gizli rate-up, "sözde-rastgele ayar" YASAK.
- **Çocuk oyuncular ve manipülasyon sınırları:**
  - Yanıltıcı "neredeyse kazanıyordun" (near-miss) animasyonu kurgulanmaz; reveal gerçek sonucu abartısız gösterir.
  - Gerçek parayla doğrudan roll satışı YOK (bkz. C6); Robux → şans manipülasyonu sınırlı ve oranı açık.
  - Sayaç baskısı ("son 3 saniye!") tarzı FOMO, event'lerde gerçek takvimle sınırlı; sahte kıtlık yaratılmaz.
  - Reveal süresi kısa tutulur ve nadir olmayan sonuçlarda atlanabilir (oyuncuyu bekletme cezası monetize edilmez — quick-roll satılırsa yalnızca konfor farkı olur, bkz. C6).

## C5. Sosyal ve Viral Tasarım

| Öğe | Karar | Not |
|---|---|---|
| Rare roll server duyurusu | 0.3 | Chat + kısa ekran bildirimi; eşik: Epic ve üzeri |
| Showcase alanı | 0.4 | Spawn plazasında poz podyumları (placeholder geometri) |
| Inspect player | 0.4 | Tıkla → equip'li mutasyonlar + koleksiyon yüzdesi |
| Collection comparison | SONRAYA | Inspect'in v2 özelliği |
| Screenshot-friendly reveal | Teknik kanca 0.5, final sunum 0.6 | Reveal anında UI gizleme + kamera odağı API'si |
| Server event (ör. "lucky hour") | Altyapı alanı 0.3, ilk kullanım post-launch | Event modifier alanı RNG matematiğinde hazır |
| Friend bonus | EKLEME | Ölçümü zor, istismara açık (alt hesap) |
| Trading/gifting | EKLEME (0.x) | R-10; post-launch ayrı karar |
| TikTok/Shorts anları | 0.6 sorumluluğu | En güçlü an: FullForm reveal dönüşümü; 0.5'teki kamera/VFX kancaları bunu mümkün kılacak şekilde tasarlandı |

## C6. Monetization İlkeleri (planlama düzeyi — ürün OLUŞTURULMAYACAK)

> **REVİZE — 2026-07-20 (S-4 kullanıcı kararı, ADR-011):** Aşağıdaki tablodaki "Luck satışı (kalıcı) RED" ve "potion oran tavanı ×2" hükümleri GEÇERSİZDİR. Güncel monetization contract listesi ve Luck stack kuralları için kanonik kaynak `10_DECISION_LOG.md` ADR-011'dir. Tablo tarihsel analiz olarak korunmuştur.

| Ürün | Karar | Fairness / exploit / retention notu |
|---|---|---|
| Auto-roll (GamePass) | ÖNER | Konfor; odds'u değiştirmez. AFK süresini artırır → sunucu doluluk maliyeti; AFK timeout ile dengelenir |
| Quick-roll / reveal atlama | ÖNER | Yalnızca zaman konforu; ücretsiz oyuncu da nadir olmayan reveal'ı atlayabilir (fark: toplu atlama) |
| Storage genişletme | ÖNER (üst sınırlı) | Shards ile de alınabilir olmalı; yalnız-Robux storage RED |
| Loadout slot | ÖNER | Salt konfor |
| Cosmetic reveal teması | ÖNER (0.6 sonrası içerik) | Odds etkisi sıfır; en etik gelir kalemi |
| Private server | ÖNER (Roblox standart) | Luck bonusu VERMEZ (aksi P2W algısı yaratır) |
| Luck satışı (kalıcı) | RED | Doğrudan P2W-benzeri odds satışı; topluluk tepki riski yüksek |
| Luck potion (süreli, Shards ile üretilebilir) | ŞARTLI ÖNER | Robux ile satılacaksa aynı potion oyun içinde de kazanılabilir olmalı; oran tavanı: ×2 |
| Battle pass / event pass | SONRAYA (post-launch) | Operasyon maliyeti; core kanıtlanmadan açılmaz |

Teknik gereklilik: **receipt idempotency, server-side grant ve ürün-ID konfigürasyonu 0.5'te teknik olarak hazır olacak** (test stub'larıyla); gerçek GamePass/Developer Product oluşturma yalnızca kullanıcı talimatıyla yapılır. Final mağaza görselleri 0.6.

## Başarı Tanımı (KPI hedefi değil, ölçüm çerçevesi)

Ticari hedef yüksek ziyaret + güçlü tekrar oynanabilirlik; hiçbir ziyaret sayısı garanti kabul edilmez. Ölçülecek göstergeler ve enstrümantasyon planı: `03_TECHNICAL_ARCHITECTURE_OPTIONS.md §D10`. Gerçek hedef değerleri closed alpha verisi görüldükten sonra belirlenecek (veri olmadan KPI uydurulmadı).
