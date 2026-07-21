# 15. 0.6 Execution Order

Statü: **KARARLANDIRILDI (2026-07-21) — sıralama/numaralandırma kullanıcı tarafından doğrudan
karar olarak verildi.** Aşağıdaki "KULLANICI KARARI" bölümü bağlayıcıdır ve bu belgenin geri
kalanındaki (tarihsel referans amaçlı korunan) "kaynakta yok" bulgusunun yerini alır.

Bu belge iki katmandan oluşur: (1) NotebookLM notebook'undan (`Mutation RNG - Master Plan`, id
`9bdffb2e-6d36-43f4-a1e8-aa97b33b24c0`) 2026-07-21'de doğrudan sorgulanarak alınan, DEĞİŞTİRİLMEDEN
aktarılan kaynak içerik (bu içerik MRNG-06X numaralandırması İÇERMİYORDU — bkz. aşağıdaki "Kaynak
Bulgusu" bölümü, tarihsel kayıt olarak korunur), ve (2) kullanıcının bu bulguyu açıkça kabul ederek
verdiği, kaynaktan ALINMAMIŞ, doğrudan proje kararı olan resmi numaralandırma/sıralama.

## KULLANICI KARARI (BAĞLAYICI, 2026-07-21) — bu bölüm geçerli sıralamadır

Kullanıcı, aşağıdaki "Kaynak Bulgusu" bölümündeki tespiti (kaynakta MRNG-06X numarası/sırası
YOK) açıkça kabul ederek, 14 pass'e şu numaralandırma/sırayı **doğrudan proje kararı olarak**
verdi — **bu sıra NotebookLM'den alınmadı, kullanıcının kendi kararıdır** ve aşağıdaki üç
seçenekli "Açık Karar" bölümünün yerini alır (o bölüm yalnız tarihsel kayıt olarak korunur):

| Sıra | MRNG ID | Pass adı | Kaynak tablo satırı (§ önceki bölüm) |
|---|---|---|---|
| 1 | **MRNG-061** | Environment Pass | Environment pass |
| 2 | **MRNG-062** | Lighting Pass | Lighting pass |
| 3 | **MRNG-063** | Mutation Asset Pass | Mutation asset pass |
| 4 | **MRNG-064** | Character Readability Pass | Character readability |
| 5 | **MRNG-065** | UI Art Pass | UI art pass |
| 6 | **MRNG-066** | UX Polish | UX polish |
| 7 | **MRNG-067** | Mobile / Console Presentation Pass | Mobile/console presentation |
| 8 | **MRNG-068** | Animation Pass | Animation pass |
| 9 | **MRNG-069** | VFX Pass | VFX pass |
| 10 | **MRNG-070** | Audio Pass | Audio pass |
| 11 | **MRNG-071** | Camera / Game-Feel Pass | Camera/game feel |
| 12 | **MRNG-072** | Accessibility Pass | Accessibility/readability |
| 13 | **MRNG-073** | Screenshot / Thumbnail Readiness | Screenshot/thumbnail readiness |
| 14 | **MRNG-074** | Final Performance Regression | Final performance regression |

**MRNG-060 (Art Direction Bible) ONAYLANDI ve DONDURULDU** — 0.6'nın görsel otoritesi budur;
`docs/planning/14_ART_DIRECTION_BIBLE.md` artık taslak değil, bağlayıcı üretim sözleşmesidir.
Onayla birlikte gelen bağlayıcı netleştirme (bu belgeye de kaydedilir, asıl kayıt
`14_ART_DIRECTION_BIBLE.md §16`'da): **rarity-renkli hale ve Specimen Ring bir sunum aracıdır,
kalıcı bir süs DEĞİLDİR** — yalnız roll reveal, showcase podyumu, uygun envanter sunumu, roll
istasyonu çerçevelemesi ve kontrollü Epic/Legendary sunum anlarında görünür; normal dünya
gezinmesinde her oyuncunun/mutasyonun etrafında SÜREKLİ AÇIK bir halka OLAMAZ.

**Uygulama kapıları (kullanıcı talimatı, bağlayıcı — ADR-017'nin varsayılan otomatik-ilerleme
davranışını bu sürüm için GEÇERSİZ KILAR):**

1. MRNG-061 + MRNG-062 tamamlanır → **DUR**, dünya + ışık incelemesi için kullanıcı onayı beklenir.
2. Onay sonrası MRNG-063 + MRNG-064 tamamlanır → **DUR**, mutasyon + karakter-okunabilirlik incelemesi.
3. Onay sonrası MRNG-065 – MRNG-067 tamamlanır → **DUR**, UI + platform-sunum incelemesi.
4. Onay sonrası MRNG-068 – MRNG-071 tamamlanır → **DUR**, tam reveal/VFX/ses/animasyon/kamera incelemesi.
5. Onay sonrası MRNG-072 – MRNG-074 tamamlanır → **DUR**, 0.6 final kapanış QA'sı.

**0.6 sert sınırı bu sırada da bağlayıcı (değişmedi):** core gameplay değişikliği yok, DataStore/
şema değişikliği yok, networking/remote-sözleşme değişikliği yok, ekonomi/monetization değişikliği
yok, yeni hook yok, yeni zone yok, yeni gameplay sistemi yok, ilgisiz exploit/teknik-borç işi yok.
Gerekli bir core-sistem düzeltmesi bulunursa 0.6'ya katılmaz — raporlanır ve ayrı bir 0.5x patch'e
ayrılır (0.5x sync-fix/LeaderboardService örneğindeki disiplinle aynı).

---

## ÖNEMLİ BULGU (kaynak — tarihsel kayıt, hâlâ doğru, artık normatif değil çünkü yukarıdaki
## kullanıcı kararı bunun yerini aldı)

Kullanıcı bu oturumda "MRNG-061'den MRNG-074'e kadar kanonik görev listesi"ni istedi. Doğrulama
sorgusuyla şu netleşti:

> **Kaynak belgede 0.6 pass'lerine atanmış MRNG-06X numaralı görev ID'leri YOKTUR.** Önceki bir
> oturum turunda kullanıcıya "MRNG-061...MRNG-074" olarak rapor edilen numaralandırılmış liste,
> NotebookLM'in kullanıcı isteği üzerine pass'leri **mantıksal olarak organize etmek için o an
> ürettiği bir sentezdi** — kaynak metinden alınmamıştı. Bu, bu oturumdaki takip sorgusuyla
> NotebookLM'in kendisi tarafından doğrulandı (aşağıdaki "Doğrulama Sorgusu Sonucu" bölümüne
> bakınız).
>
> Kaynak belge yalnızca **15 satırlık, numarasız bir "Pass" tablosu** içeriyor (1 satırı zaten
> tamamlanmış MRNG-060 = Art direction bible'a karşılık geliyor, geri kalan 14 satır isimlendirilmiş
> ama numaralandırılmamış iş paketleri). Kaynak, bu pass'lerin **yürütme sırasını veya
> bağımlılık grafiğini AÇIKÇA TANIMLAMIYOR** — yalnız 0.6'nın giriş/çıkış koşullarını tanımlıyor.

**Sonuç:** Aşağıdaki tablo kaynağın BİREBİR aktarımıdır — numaralandırma veya sıralama KARARI
bu belgede alınmamıştır, çünkü kaynakta yok. Kullanıcının açık kararı olmadan MRNG-061...074
numaraları bu 14 pass'e atanmayacak (bu, tam olarak "icat etme" yasağının kapsadığı durum).

---

## Kaynaktan Birebir Alınan Pass Tablosu (numarasız, sıra kaynaktaki gibi — sıra=yürütme sırası GARANTİSİ YOK)

| # (yalnız bu belgedeki satır no, MRNG ID DEĞİL) | Pass | İçerik (kaynaktan) | Sorumlu aday (kaynaktan) |
|---|---|---|---|
| 1 | Art direction bible | Palet, malzeme dili, rarity renk/ışık kodları, referanslar | art-director (uyarlanmış) + kullanıcı — **TAMAMLANDI, bu MRNG-060'tır** |
| 2 | Environment pass | Spawn plazası, zone'ların final geometri/dokusu | world-builder |
| 3 | Mutation asset pass | Katalogdaki `assets` alanlarının final accessory/mesh/texture ile doldurulması | ana Claude + insert_asset/generate_mesh değerlendirmesi |
| 4 | Character readability | Kalabalıkta rarity'nin okunması; siluet kontrolü | art-director |
| 5 | UI art pass | Placeholder UI'ın final görsel diline taşınması (logic'e dokunmadan) | ui-designer |
| 6 | UX polish | Akış sürtünmeleri, mikro-etkileşimler | ui-designer + ana Claude |
| 7 | Animation pass | Reveal/equip/idle polish animasyonları | ana Claude (HookBus üzerinden) |
| 8 | VFX pass | Reveal katman VFX'i, aura'lar, zone ambiyansı (05 bütçeleri içinde) | vfx-designer |
| 9 | Lighting pass | Zone mood'ları, post-processing | lighting-director |
| 10 | Audio pass | SFX + ambient + müzik; AudioBus kancaları doldurulur | sound-designer |
| 11 | Camera/game feel | Reveal kamera koreografisi, shake/fov kancaları | ana Claude |
| 12 | Accessibility/readability | Renk körlüğü kontrolü, metin ölçekleri, ses altyazı kararı | ana Claude |
| 13 | Mobile/console presentation | Safe area, buton boyutları, konsol odak navigasyonu | ui-designer |
| 14 | Screenshot/thumbnail readiness | Showcase sahneleri, tanıtım karesi altyapısı | showcase-photographer (büyük uyarlama sonrası) |
| 15 | Final performance regression | 05 bütçelerinin final asset'lerle yeniden ölçümü | roblox-playtester (uyarlanmış) |

**Not — tablo satır sırası ile 14 kalan pass:** MRNG-060 zaten tamamlandığından, geri kalan
14 satır sayıca `MRNG-061..MRNG-074` aralığına denk düşüyor — ama bu bir TESADÜF/sayısal
uyum'dur, kaynağın kendisinin bu numaraları atadığı anlamına GELMEZ. Bu numaraları resmi
olarak atamak ayrı bir kullanıcı kararıdır (bkz. "Açık Karar" bölümü).

## 0.6 Giriş/Çıkış Koşulları (kaynaktan birebir alıntı)

> "0.6 giriş koşulu: 0.5 kapısı imzalı + hook contract'lar dondurulmuş. 0.6 DoD: tüm pass'ler
> tamam, performans regresyonu yeşil, kullanıcı görsel onayı. Bugün 0.6 için hiçbir asset
> üretilmedi ve üretilmeyecek (kural: CLAUDE.md)."

Giriş koşulu karşılandı (0.5 kapısı imzalı — `docs/handoffs/0.5_COMPLETION.md`; hook contract
dondu — `docs/contracts/HOOK_CONTRACT.md`, MRNG-053). Çıkış koşulu henüz karşılanmadı (pass'ler
başlamadı; kullanıcı görsel onayı — bu oturumun konusu, henüz verilmedi).

## Doğrulama Sorgusu Sonucu (kaynak-tanık, tam alıntı)

Bu oturumda NotebookLM'e doğrudan soruldu: *"kaynak belgede bu pass tablosunun satırlarına
MRNG-0XX numaraları atanmış mı, ve tablo sırası yürütme/bağımlılık sırası mı, yoksa sıra
belgenin başka bir yerinde mi tanımlı?"* Yanıt (özet, birebir):

> "Based on the source document, no explicit MRNG-0XX task ID numbers are assigned to the 0.6
> passes anywhere in the text. [...] the execution order and specific dependencies [...] are
> not specified anywhere in the document. The source text simply presents the passes as a list
> of independent work packages ('ayrı iş paketi') in a single table [...] The detailed phases,
> prerequisites, and MRNG-061 through MRNG-074 task IDs provided in our previous conversation
> were generated at your request to organize them logically, rather than being drawn from the
> source text itself."

---

## Açık Karar (ÇÖZÜLDÜ — tarihsel kayıt)

Bu bölüm, kullanıcı kararından ÖNCE sunulan üç seçeneği tarihsel kayıt olarak korur. Kullanıcı
seçenek 1'i ("kendi sırasını verir") kullandı — yukarıdaki "KULLANICI KARARI" tablosu seçenek 2
(kaynak tablo satır sırası) ile BİREBİR aynı çıktı, ama resmi statüsü kaynaktan DEĞİL, kullanıcının
doğrudan onayından gelir (bu ayrım önemli: kaynak bu sırayı önermedi, kullanıcı bu sırayı kendi
kararıyla SEÇTİ). Seçenek 3 (bağımlılık-bazlı yeniden sıralama) kullanılmadı.

1. Kullanıcı kendi sırasını/numaralandırmasını verir — **KULLANILAN SEÇENEK.**
2. Tablo satır sırası, çalışma sırası olarak kabul edilir — sonuç olarak aynı sıraya denk geldi.
3. `14_ART_DIRECTION_BIBLE.md` §13'teki bağımlılık mantığına göre yeniden sıralanır — kullanılmadı.

Artık geçerli olan TEK kaynak yukarıdaki "KULLANICI KARARI" bölümüdür.
