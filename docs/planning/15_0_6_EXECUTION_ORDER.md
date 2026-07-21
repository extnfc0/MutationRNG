# 15. 0.6 Execution Order — NotebookLM'den Doğrudan Alınan Kaynak İçerik

Statü: **kaynak doğrulaması tamamlandı, ancak sıralama/numaralandırma AÇIK KARAR** (aşağıya bakınız).
Bu belge NotebookLM notebook'undan (`Mutation RNG - Master Plan`, id `9bdffb2e-6d36-43f4-a1e8-aa97b33b24c0`)
2026-07-21'de iki ayrı sorguyla alınan içeriği DEĞİŞTİRMEDEN, İCAT ETMEDEN aktarır (CLAUDE.md:
"NotebookLM erişilemezse: plan icat edilmez... dur ve raporla" — bu kural, kaynağın istenen
detayı İÇERMEDİĞİ durumda da aynen uygulanır: eksik detay icat edilmez, eksiklik raporlanır).

## ÖNEMLİ BULGU — okumadan önce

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

## Açık Karar (kullanıcıdan bekleniyor)

Kaynak, bu 14 pass için ne resmi MRNG numarası ne de zorunlu yürütme sırası veriyor. Üç seçenek
var, hiçbiri bu belgede otomatik uygulanmadı:

1. **Kullanıcı kendi sırasını/numaralandırmasını verir** — bu belgeye o zaman kaydedilir.
2. **Tablo satır sırası, çalışma sırası olarak kabul edilir** (yukarıdaki 2-15 satırları, sırayla
   MRNG-061..MRNG-074 olarak numaralandırılır) — ama bu yalnız kullanıcı açıkça onaylarsa
   resmileşir; kaynağın kendisi bu sırayı önermiyor.
3. **`14_ART_DIRECTION_BIBLE.md` §13'teki bağımlılık mantığına göre yeniden sıralanır**
   (world-builder → lighting-director → vfx-designer → sound-designer → ui-designer →
   art-director → showcase-photographer — bu, geometri/ışık/VFX/ses/UI katman bağımlılığına
   dayanan MANTIKLI bir sıra ama yine kaynaktan DEĞİL, bu oturumda üretilen bir öneri).

**Bu belge, kullanıcı bu üç seçenekten birini (veya kendi sırasını) onaylayana kadar
MRNG-061..074 numaralarını hiçbir pass'e RESMİ OLARAK ATAMAZ.** CLAUDE.md'nin bağlayıcı kuralı
gereği: hiçbir implementasyon görevi bu karar netleşmeden başlamaz.
