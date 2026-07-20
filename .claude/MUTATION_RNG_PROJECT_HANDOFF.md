# Mutation RNG - Proje Devir Dosyası

**Tarih:** 20 Temmuz 2026  
**Durum:** Planning / Pre-0.1  
**Hazırlayan:** ChatGPT  

Bu belge, Mutation RNG Roblox projesi hakkında bu konuşmada asistan tarafından üretilen fikirleri, alınan bağlayıcı kararları, iptal edilen önerileri, Claude Code/Roblox Studio MCP araştırmasını, subagent seçimini ve bundan sonra kullanılacak ayrıntılı planlama promptunu tek yerde toplar.

Belgenin amacı, yeni bir Claude Code oturumuna veya başka bir geliştiriciye bağlam kaybı olmadan devir yapmaktır. Bu belge bir implementasyon raporu değildir; şu ana kadar oyun kodu veya Roblox Studio içeriği üretilmemiştir.

## 1. Yönetici Özeti

- Projenin çalışma adı Mutation RNG'dir.
- Ana fikir: oyuncular aura yerine karakter görünüşünü veya vücut parçalarını değiştiren mutasyonlar rollar; bunları toplar, takar, sergiler ve ilerleme sistemlerinde kullanır.
- Sürüm 0.1-0.5 tamamen teknik geliştirme dönemidir. Bu beş sürümün sistem dağılımını Claude Code, bağımlılık ve risk analizine göre kendisi belirleyecektir.
- Sürüm 0.6 final görsel, ses ve presentation üretimine ayrılmıştır.
- Claude Code, Roblox Studio'nun yerleşik MCP sunucusu üzerinden Studio'yu inceleyecek ve ileride kontrollü değişiklikler yapacaktır.
- GitHub'daki ClaudeBlox agent dosyaları seçilerek kullanılabilir; ancak ClaudeBlox'un eski haricî MCP kurulum akışı kullanılmamalıdır.
- Bir sonraki adım implementasyon değil, çok ayrıntılı planlama ve proje denetimidir.

## 2. Konsept Üzerinde Yapılan Çalışmalar

- İlk olarak co-op korku ve sosyal kaos temalı farklı oyun fikirleri üretildi. Kullanıcı bunları reddetti ve RNG türü istedi.
- RNG talebi üzerine Mutation RNG konsepti önerildi.
- Önerilen temel yapı; kafa, kol, gövde, bacak, kanat ve kuyruk gibi slotlara mutasyon takılabilmesi; nadir parçaların karakteri görsel olarak belirgin biçimde değiştirmesi; uygun parçaların set veya gizli form oluşturabilmesi fikrine dayanıyordu.
- Biome bazlı mutation pool, boss/aktif oynanış, shard/potion, server-wide rare pull duyurusu ve sosyal sergileme mekanikleri olası sistemler olarak sunuldu.
- Bu ayrıntıların tamamı bağlayıcı tasarım kararı değildir. Mutation RNG çekirdeği kabul edilmiştir; kalan ürün tasarımını Claude ayrıntılı planlama aşamasında değerlendirecektir.

## 3. Sürüm Yönetimi Konusunda Alınan Kararlar

- İlk asistan önerisinde 0.1 roll, 0.2 equip, 0.3 set/biome, 0.4 boss/economy, 0.5 görev/data/monetization ve 0.6 visuals şeklinde örnek bir dağılım yapıldı.
- Kullanıcı bu dağılımı iptal etti. 0.1-0.5'in içeriği Claude tarafından yeniden planlanacak.
- Değiştirilemez tek yapı şudur: 0.1, 0.2, 0.3, 0.4 ve 0.5 teknik sürümlerdir; 0.6 görsel, ses ve genel polish sürümüdür.
- 0.6 kritik teknik sistemlerin tamamlandığı bir kurtarma sürümü olmayacaktır.
- 0.5 sonunda oyun placeholder sunumla baştan sona oynanabilir, güvenli, kaydedilebilir ve test edilebilir olmalıdır.
- VFX, ses, kamera ve UI için gerekli tetikleme API'leri teknik dönemde kurulabilir; final içerik ve sanat üretimi 0.6'da yapılır.

## 4. Claude Code ve Roblox Studio MCP Araştırması

- Roblox Studio'da yerleşik bir MCP sunucusu bulunmaktadır. Assistant > Manage MCP Servers > Enable Studio as MCP server yolu ile açılır ve Claude Code Quick Connect desteklenir.
- Bağlantı sonrası Claude Code açık Studio session'ındaki DataModel'i inceleyebilir, script ve object'lerle çalışabilir, Luau çalıştırabilir ve playtest süreçlerine katılabilir.
- Roblox'un eski açık kaynak studio-rust-mcp-server projesi aktif geliştirmeyi bırakmış ve yerleşik Studio MCP sunucusunu önermiştir.
- Bu nedenle ana karar: üçüncü taraf MCP ile başlamamak, Roblox Studio'nun yerleşik MCP'sini kullanmaktır.
- Roblox'un coding harness rehberi, Git, proje klasörü, Script Sync ve MCP bağlantısını birlikte kullanan bir geliştirme akışı tarif eder. Mevcut proje kurulumu bu rehbere göre keşif aşamasında doğrulanmalıdır.

## 5. GitHub Subagent Araştırması ve Seçim

- Claude Code proje kapsamlı subagent dosyalarını `.claude/agents/` altında destekler ve alt klasörleri recursive tarar.
- ClaudeBlox deposu 21 uzman agent içerir. Agent alanları mimari, Luau, world building, UI/VFX/ses, test ve publish olarak ayrılmıştır.
- ClaudeBlox MIT lisanslıdır; ancak kendi README'sindeki haricî MCP kurulumu güncel ana yöntem olarak kabul edilmemelidir.
- Projeye tüm ClaudeBlox pipeline'ı kopyalanmamalıdır. Yalnızca gerekli agent dosyaları alınmalı, her biri kullanılmadan önce denetlenmelidir.
- Agent dosyalarının eski tool adları, özel klasör varsayımları, publish davranışı ve oyun türü varsayımları kontrol edilmelidir.

## 6. Seçilen Teknik Agentlar

| Agent | Rol | Not |
|---|---|---|
| `roblox-architect` | Teknik mimari ve sürüm bağımlılıkları | Öncelikli; yine de prompt/tool denetimi gerekli |
| `luau-scripter` | Luau feasibility ve ileride implementasyon | Planlama aşamasında kod yazmadan feasibility |
| `luau-reviewer` | Güvenlik, bug ve exploit incelemesi | Öncelikli |
| `general-purpose-luau-notes` | Luau best-practice referansı | Agent mı referans mı olduğu frontmatter ile doğrulanmalı |
| `roblox-playtester` | Studio yapısal test ve test planı | MCP araç adları doğrulanmalı |
| `analytics` | ClaudeBlox pipeline kalite analizi | Oyun içi analytics agentı olduğu varsayılmamalı; büyük olasılıkla uyarlama gerekli |

## 7. 0.6 İçin Ayrılan Görsel Agentlar

| Agent | Rol |
|---|---|
| `world-builder` | 0.6 environment üretimi |
| `ui-designer` | 0.6 final UI |
| `vfx-designer` | 0.6 final VFX |
| `sound-designer` | 0.6 ses ve müzik tasarımı |
| `lighting-director` | 0.6 lighting/post-processing |
| `art-director` | 0.6 görsel tutarlılık denetimi |
| `showcase-photographer` | 0.6 tanıtım görselleri |

## 8. Şimdilik Kullanılmaması Önerilen Agentlar

- **`computer-player`:** Ek Python bridge, game state ve otomasyon bağımlılıkları vardır; agent dosyası tek başına yeterli değildir.
- **`roblox-publisher`:** Kullanıcı açıkça publish istemeden çağrılmamalıdır.
- **`ai-developer`:** Agent üretimi/orchestration kapsamı başlangıç için gereksiz karmaşıklık yaratabilir.
- **`story-teller`:** Mutation RNG ilk teknik planı için zorunlu değildir.
- **`enemy-designer`:** Boss/aktif gameplay kesinleşmeden gerekli değildir.

## 9. Agentları Seçerek Çekme Scripti

```powershell
# Proje klasöründe çalıştır
Remove-Item ".claudeblox-temp" -Recurse -Force -ErrorAction SilentlyContinue

git clone --depth 1 https://github.com/Claudeblox/claudeblox.git .claudeblox-temp

New-Item -ItemType Directory -Force ".claude\agents\technical" | Out-Null
New-Item -ItemType Directory -Force ".claude\agents\visual" | Out-Null

$technicalAgents = @(
    "roblox-architect.md",
    "luau-scripter.md",
    "luau-reviewer.md",
    "general-purpose-luau-notes.md",
    "roblox-playtester.md",
    "analytics.md"
)

$visualAgents = @(
    "world-builder.md",
    "ui-designer.md",
    "vfx-designer.md",
    "sound-designer.md",
    "lighting-director.md",
    "art-director.md",
    "showcase-photographer.md"
)

foreach ($agent in $technicalAgents) {
    $source = ".claudeblox-temp\.claude\agents\$agent"
    if (Test-Path $source) {
        Copy-Item $source ".claude\agents\technical\$agent" -Force
    } else {
        Write-Warning "Teknik agent bulunamadı: $agent"
    }
}

foreach ($agent in $visualAgents) {
    $source = ".claudeblox-temp\.claude\agents\$agent"
    if (Test-Path $source) {
        Copy-Item $source ".claude\agents\visual\$agent" -Force
    } else {
        Write-Warning "Görsel agent bulunamadı: $agent"
    }
}

Remove-Item ".claudeblox-temp" -Recurse -Force

Get-ChildItem ".claude\agents" -Recurse -Filter "*.md" |
    Select-Object FullName
```

## 10. Bugünkü Bağlayıcı Proje Durumu

- Oyun konsepti: Mutation RNG.
- Nihai mekanik listesi henüz kilitli değildir.
- 0.1-0.5 teknik sürümlerdir ve dağılımı Claude planlayacaktır.
- 0.6 final görsel, ses ve presentation sürümüdür.
- Yerleşik Roblox Studio MCP kullanılacaktır.
- ClaudeBlox agentları körlemesine kullanılmayacak, önce denetlenecektir.
- Implementasyon başlamamıştır.
- Sıradaki işlem: aşağıdaki master planlama promptunu Claude Code'a vermek.

## 11. Doğrulanmış Kaynaklar

1. **Roblox Studio MCP documentation:** https://create.roblox.com/docs/studio/mcp  
   Yerleşik MCP, Quick Connect, Claude Code desteği ve bağlantı doğrulaması.
2. **Roblox coding harness guide:** https://create.roblox.com/docs/ai/build  
   MCP, Git ve Script Sync tabanlı geliştirme akışı.
3. **Claude Code subagents documentation:** https://code.claude.com/docs/en/sub-agents  
   `.claude/agents/`, recursive discovery, scope ve frontmatter davranışı.
4. **ClaudeBlox repository:** https://github.com/Claudeblox/claudeblox  
   21 agent listesi, proje yapısı ve MIT lisansı.
5. **Roblox studio-rust-mcp-server:** https://github.com/Roblox/studio-rust-mcp-server  
   Eski referans sunucunun geliştirmesinin durdurulması ve yerleşik MCP önerisi.

---

# MUTATION RNG - CLAUDE CODE MASTER PLANLAMA PROMPTU

Sen bu projede baş geliştirici değil; **baş teknik planlamacı, Roblox sistem mimarı, ürün tasarımcısı, güvenlik denetçisi ve geliştirme koordinatörüsün**. Bu ilk çalışma yalnızca keşif, analiz, karar verme ve ayrıntılı plan üretme aşamasıdır.

Roblox Studio'nun yerleşik MCP sunucusuna, proje klasörüne, Git deposuna ve proje kapsamındaki Claude Code subagent dosyalarına erişimin olduğu varsayılmaktadır. Ancak erişimi varsayarak ilerleme: önce bağlantıları ve mevcut durumu doğrula.

---

## 1. PROJE KİMLİĞİ

Çalışma adı: **Mutation RNG**

Platform: Roblox

Ana tür: RNG / collection / progression / social flex

Temel oyuncu fantezisi:

- Oyuncular sıradan aura yerine karakterlerinin görünüşünü, vücut parçalarını veya formunu değiştiren mutasyonlar rollar.
- Mutasyonlar toplanabilir, saklanabilir, takılabilir, sergilenebilir ve uygun görülürse set veya form sistemleriyle birleştirilebilir.
- Çok nadir sonuçlar oyuncu açısından sosyal statü, koleksiyon değeri ve güçlü bir “çıktı” anı üretmelidir.
- Oyun yalnızca AFK auto-roll ekranı olmamalıdır; roll sonucunun kullanıldığı, sergilendiği veya ilerlemeyi etkilediği anlamlı sistemler bulunmalıdır.
- Projenin ticari hedefi yüksek ziyaret ve güçlü tekrar oynanabilirliktir; ancak hiçbir ziyaret sayısını garanti edilmiş kabul etme.

Şu an kesinleşmemiş ayrıntıları otomatik olarak nihai gerçek kabul etme. Mutation RNG kimliğini koruyarak seçenekleri değerlendir, en iyi seçeneği seç ve gerekçelendir.

---

## 2. DEĞİŞTİRİLEMEZ SÜRÜM KURALI

Proje 0.1, 0.2, 0.3, 0.4, 0.5 ve 0.6 sürümleri üzerinden ilerleyecek.

### 0.1-0.5: Teknik geliştirme dönemi

0.1, 0.2, 0.3, 0.4 ve 0.5 sürümlerinin içeriğini, sırasını ve kapsamını **sen belirleyeceksin**.

Bu beş sürümde amaç:

- Teknik temelleri kurmak
- Core gameplay loop'u tamamlamak
- Veri modelini ve persistence sistemini güvenli hâle getirmek
- Multiplayer ve networking davranışını doğrulamak
- İçerik ekleme pipeline'ını kurmak
- Placeholder UI, placeholder VFX, placeholder ses ve basit map geometry ile oyunu baştan sona oynanabilir hâle getirmek
- 0.6 başlamadan önce kritik teknik borcu ve mimari belirsizliği kapatmak

0.1-0.5 sürümleri için kullanıcı tarafından önceden belirlenmiş bir dağılım yoktur. Önceki konuşmalarda önerilmiş olabilecek “0.1 roll sistemi, 0.2 equip...” gibi dağılımlar **bağlayıcı değildir ve iptal edilmiştir**. Teknik sürüm dağılımını bağımlılıklar, risk ve test edilebilirlik üzerinden yeniden oluştur.

### 0.6: Görsel, ses ve presentation üretimi

0.6 yalnızca aşağıdaki alanların final üretimi ve polish'i içindir:

- Final environment art ve map presentation
- Final UI görsel tasarımı
- Final mutation presentation
- Animasyon polish'i
- VFX
- Roll reveal/cinematic presentation
- Lighting ve post-processing
- Kamera efektleri
- Ses efektleri
- Müzik
- Feedback efektleri
- Mobile/console görsel uyarlama
- Genel sanat yönetimi ve tutarlılık
- Tanıtım ekran görüntüleri ve gerekirse mağaza görsellerine hazırlık

0.6 aşağıdakiler için kullanılamaz:

- Eksik core gameplay sistemi
- Bitmemiş DataStore veya inventory sistemi
- Networking mimarisi değişikliği
- Büyük exploit düzeltmeleri
- Core progression'ın ilk kez eklenmesi
- Eksik mobile input sistemi
- Baştan yazılması gereken temel modüller
- “Sonra yaparız” denilerek ertelenmiş kritik teknik işler

Önemli sınır:

- 0.1-0.5 döneminde final görsel üretim yapılmaz.
- Ancak 0.6'nın çalışabilmesi için gerekli **teknik sunum kancaları** 0.5'e kadar kurulmalıdır. Örneğin VFX tetik eventleri, animation state API'si, audio event routing, UI data binding ve kamera feedback arayüzleri teknik altyapıdır; final asset ve polish değildir.

---

## 3. PLANLAMA AŞAMASININ ANA KURALI

Bu prompt çalıştırıldığında oyun sistemi implementasyonuna başlama.

İzin verilen değişiklikler:

- Proje dosyalarını okumak
- Roblox Studio DataModel'i MCP üzerinden incelemek
- Scriptleri ve önemli instance'ları okumak
- Git durumunu incelemek
- Agent dosyalarını denetlemek
- `docs/planning/` altında planlama belgeleri oluşturmak
- Gerekirse yalnızca planlama kurallarını içeren proje `CLAUDE.md` dosyasını oluşturmak veya dikkatli şekilde güncellemek
- Karar kayıtları ve backlog oluşturmak

İzin verilmeyen değişiklikler:

- Gameplay scripti yazmak veya değiştirmek
- Roblox Studio içine yeni gameplay object'i eklemek
- Var olan Studio object'lerini silmek veya taşımak
- UI, map, VFX, ses veya lighting üretmek
- DataStore'a gerçek veri yazmak
- Oyunu publish etmek
- GamePass veya Developer Product oluşturmak
- Mevcut çalışan sistemi “daha temiz olur” gerekçesiyle yeniden yazmak

Herhangi bir MCP işlemi başarısız olursa bunu gizleme. Hangi işlemde, hangi hata ile ve planı nasıl etkilediğini kaydet.

---

## 4. KULLANILACAK ARAÇ VE SUBAGENT POLİTİKASI

Proje kapsamındaki agentlar `.claude/agents/` altında bulunabilir. Claude Code bu klasörü ve alt klasörlerini recursive olarak okuyabilir.

Beklenen teknik agent adayları:

- `roblox-architect`
- `luau-scripter`
- `luau-reviewer`
- `general-purpose-luau-notes`
- `roblox-playtester`
- `analytics`

Beklenen görsel agent adayları:

- `world-builder`
- `ui-designer`
- `vfx-designer`
- `sound-designer`
- `lighting-director`
- `art-director`
- `showcase-photographer`

Kurallar:

1. Önce bütün agent dosyalarını oku ve denetle.
2. YAML frontmatter, `name`, `description`, model, tools, permission ve MCP beklentilerini kontrol et.
3. Aynı `name` değerine sahip duplicate agent olup olmadığını kontrol et.
4. Agent içindeki eski haricî Roblox MCP araç adlarını tespit et.
5. ClaudeBlox'a özgü klasör, pipeline, oyun türü veya publish varsayımlarını tespit et.
6. Agentları doğrudan güvenilir kabul etme.
7. Planlama sırasında teknik agentlar yalnızca analiz ve feasibility değerlendirmesi için kullanılabilir.
8. Görsel agentları 0.6 başlamadan **uygulama amacıyla çağırma**. İlk roadmap hazırlanırken 0.6'nın kapsamı ana Claude tarafından tanımlanabilir; görsel agentlar asset üretmemeli ve Studio'yu değiştirmemelidir.
9. `analytics` agentının adının oyun içi ürün analitiği anlamına geldiğini varsayma; gerçek promptunu okuyup rolünü sınıflandır.
10. `computer-player` gibi ek Python bridge veya özel runtime isteyen agentları, bağımlılıkları doğrulanmadan kullanma.
11. `roblox-publisher` agentını kullanıcı açıkça publish talimatı vermeden çağırma.
12. Her agent için şu kararlardan birini ver:
    - Kullanıma hazır
    - Küçük uyarlama gerekli
    - Büyük uyarlama gerekli
    - Bu projede kullanılmamalı

Agent denetiminin sonucunu `docs/planning/AGENT_AUDIT.md` dosyasına yaz.

---

## 5. PLANLAMA SÜRECİ - ZORUNLU AŞAMALAR

Aşağıdaki aşamaları sırayla yürüt. Bir aşama tamamlanmadan sonraki aşamaya geçme. Her aşamanın bulgularını dosyaya işle.

### Aşama A - Ortam ve bağlantı doğrulaması

Kontrol et:

- Çalışılan proje klasörünün tam yolu
- Git repository olup olmadığı
- Aktif branch
- Uncommitted değişiklikler
- `.gitignore`
- `CLAUDE.md`
- `.claude/agents/`
- Mevcut `docs/` içeriği
- Script Sync veya benzeri source-of-truth sistemi kullanılıp kullanılmadığı
- Roblox Studio'nun açık olup olmadığı
- Yerleşik Roblox Studio MCP bağlantısının çalışıp çalışmadığı
- Birden fazla Studio instance'ı varsa doğru instance'ın aktif olup olmadığı
- Açık place'in adı ve kimliği
- Place'in boş, kısmi veya mevcut bir projeden türetilmiş olup olmadığı

MCP bağlantısını yalnızca “connected” metniyle değil, güvenli ve read-only bir sorguyla doğrula. Örneğin DataModel/service listesi veya Workspace içeriğini oku. Bu aşamada hiçbir object yaratma.

Çıktı:

`docs/planning/00_ENVIRONMENT_AND_CONNECTION_REPORT.md`

### Aşama B - Mevcut proje keşfi

Roblox Studio ve repository üzerinde ayrıntılı keşif yap:

- Explorer hiyerarşisi
- Workspace
- ReplicatedStorage
- ServerScriptService
- ServerStorage
- StarterPlayer
- StarterGui
- StarterPack
- SoundService
- Lighting
- TextChatService
- CollectionService tag kullanımı
- PhysicsService collision groups
- MemoryStoreService kullanımı
- DataStoreService kullanımı
- MarketplaceService kullanımı
- AnalyticsService veya özel analytics kullanımı
- RemoteEvent/RemoteFunction listesi
- BindableEvent/BindableFunction listesi
- ModuleScript bağımlılıkları
- Client/server sorumluluk ayrımı
- Var olan RNG, inventory, data, UI, character veya mutation kodları
- Hardcoded content tanımları
- Test veya debug scriptleri
- Kullanılmayan, duplicate veya conflict üreten object/scriptler

Her önemli sistem için şunları kaydet:

- Konumu
- Amacı
- Source of truth
- Bağımlılıkları
- Yeniden kullanılabilirliği
- Risk düzeyi
- Korunmalı / uyarlanmalı / kaldırılmalı / yeniden yazılmalı kararı

Kod incelemesinde dosya veya instance yollarını açıkça yaz. Kanıt olmadan “temiz”, “güvenli” veya “çalışıyor” deme.

Çıktı:

`docs/planning/01_CURRENT_PROJECT_AUDIT.md`

### Aşama C - Konsept ve ürün tasarımı

Mutation RNG için sağlam bir ürün tanımı oluştur. Şu konuları değerlendir:

#### C1. Core fantasy

- Oyuncu tam olarak ne rolluyor?
- Mutasyon “vücut parçası”, “tam form”, “trait”, “aura” veya hibrit sistem mi?
- Oyuncu nadir mutasyonu neden istiyor?
- Nadirlik sadece kozmetik mi, güç mü, collection mı, sosyal statü mü?
- Güç veriyorsa pay-to-win ve balance nasıl kontrol edilir?

#### C2. Core loop

İlk girişten uzun vadeli oyuna kadar açıkla:

- Spawn
- Tutorial/FTUE
- İlk roll
- Reveal
- Inventory'ye eklenme
- Equip veya salvage kararı
- İlerleme
- Yeni içerik açma
- Sosyal sergileme
- Session objective
- Oyundan çıkış ve geri gelme nedeni

Core loop'u 30 saniye, 5 dakika, 20 dakika ve günlük geri dönüş ölçeklerinde tanımla.

#### C3. Meta progression

Aşağıdakilerin gerekli olup olmadığını değerlendir:

- Luck progression
- Roll speed
- Storage
- Mutation mastery
- Collection index
- Set completion
- Biome unlock
- Quest
- Daily/weekly objective
- Boss veya active gameplay
- Crafting/salvage
- Pity/protection
- Trading
- Leaderboards
- Titles/badges
- Server-wide rare roll announcements
- Limited/event mutations

Her sistem için “ekle”, “sonraya bırak”, “ekleme” kararı ve gerekçe yaz. Scope şişirmemek için her güzel fikri roadmap'e sokma.

#### C4. RNG etiği ve şeffaflığı

- Gösterilen odds gerçek odds ile eşleşmeli mi?
- Luck, potion, biome veya event modifier odds'u nasıl etkiler?
- Oyuncuya effective chance nasıl gösterilir?
- Pity varsa nasıl açıklanır?
- Çocuk oyuncular ve monetization açısından hangi manipülatif tasarımlardan kaçınılmalı?

#### C5. Sosyal ve viral tasarım

- Rare roll server feedback
- Avatar/form showcase alanı
- Inspect player
- Collection comparison
- Screenshot-friendly reveal
- Server event
- Friend bonus olup olmaması
- Trading veya gifting riskleri
- TikTok/Shorts üretilebilecek anlar

#### C6. Monetization ilkeleri

Planlama düzeyinde değerlendir:

- Auto-roll
- Quick-roll
- Storage
- Loadout slot
- Cosmetic reveal
- Private server value
- Luck satışı
- Potion satışı
- Battle pass veya event pass

Her monetization maddesi için fairness, exploit ve retention etkisini yaz. Monetization'ı 0.6'ya bırakma; final satış görselleri 0.6 olabilir ama ürün ve güvenlik temeli teknik roadmap içinde yer almalıdır.

Çıktı:

`docs/planning/02_GAME_DESIGN_FOUNDATION.md`

### Aşama D - Teknik mimari seçenek analizi

Tek bir mimariye atlamadan önce en az iki uygulanabilir mimari yaklaşım üret ve karşılaştır. Ardından birini öner.

Değerlendirilecek alanlar:

#### D1. Source-of-truth ve proje senkronizasyonu

- Studio-first
- Filesystem-first
- Script Sync
- Git workflow
- Place dosyasının repository dışında tutulması
- Rollback ve backup yaklaşımı

#### D2. Explorer yapısı

Önerilen Roblox service hierarchy'sini ayrıntılı ver. Örneğin hangi klasör ve modüller:

- ReplicatedStorage
- ServerScriptService
- ServerStorage
- StarterPlayerScripts
- StarterGui
- SoundService
- Lighting

Her klasörün sorumluluğunu tanımla.

#### D3. Kod organizasyonu

Aşağıdaki katmanlar için karar ver:

- Shared definitions
- Server services
- Client controllers
- Networking layer
- Persistence
- Character presentation
- UI state
- Analytics events
- Test utilities
- Development-only tools

“Service/controller” isimlerini körü körüne kullanma; küçük proje için gereksiz soyutlama varsa sadeleştir.

#### D4. Mutation data pipeline

Data-driven mutation tanım formatı tasarla. Örnek alanları değerlendir:

- Stable mutation ID
- Display name
- Rarity ID
- Base odds/weight
- Slot veya body region
- Equip compatibility
- Asset references
- Animation references
- VFX/audio hooks
- Biome/source
- Set tags
- Duplicate handling
- Salvage value
- Limited/event metadata
- Release version
- Enabled/disabled flag
- Server-only fields
- Client-safe presentation fields

Mutation content eklemek için gelecekte bir geliştiricinin kaç dosya değiştirmesi gerektiğini minimize et.

#### D5. Avatar ve rig kararı

- R15 only, R6 only veya destek stratejisi
- HumanoidDescription
- Accessories
- MeshParts
- Weld/Motor6D
- Character respawn
- Layered clothing compatibility
- Avatar scaling
- Body part replacement riskleri
- Animation compatibility
- Mobile performance

Mutation sistemi avatarı bozmayacak şekilde planlanmalı. Kararı gerekçelendir.

#### D6. Networking ve server authority

- Roll request flow
- Rate limiting
- Server-side RNG
- Reward grant
- Inventory mutation
- Equip request
- Client reveal synchronization
- Remote payload schema
- Validation
- Replay/duplicate request koruması
- Server timestamp veya nonce gereksinimi
- Error response standardı

Her RemoteEvent/RemoteFunction için amaç, yön, payload, validation ve abuse limitlerini planla.

#### D7. Persistence

- Player data schema
- Stable IDs
- Schema version
- Migration
- Session locking
- Retry/backoff
- Autosave
- BindToClose
- PlayerRemoving
- Failed load state
- Read-only/fallback mode
- Duplicate reward prevention
- Corruption recovery
- Data size budgeting
- Save queue
- Server crash senaryosu

Üçüncü taraf persistence kütüphanesi önerilecekse güncellik, bakım, lisans ve vendor lock-in gerekçesini yaz. Otomatik olarak herhangi bir paketi kurma.

#### D8. RNG matematiği

- Weight vs explicit odds modeli
- 1/N gösterimi
- Floating point hassasiyeti
- Çok büyük nadirlikler
- Luck multiplier
- Additive vs multiplicative modifier
- Pity
- Biome pool
- Event modifiers
- Guaranteed roll
- Seed yönetimi
- Exploit yüzeyi
- Distribution simulation
- Audit logging

Oyuncuya gösterilen rarity ile gerçek selection algorithm arasında uyuşmazlık yaratma.

#### D9. Economy

- Currency kaynakları ve sink'leri
- Duplicate mutation handling
- Salvage/crafting
- Potion üretimi
- Inflation
- Exploit sonucu economy rollback gereksinimi
- Trading varsa dupe prevention

#### D10. Analytics ve canlı operasyon

Planla:

- FTUE funnel
- First roll
- First equip
- First rare pull
- Session length
- Rolls per session
- Inventory full
- Progression bottleneck
- Biome unlock
- Monetization conversion
- Retention cohorts
- Error telemetry
- Data load/save failure
- Remote abuse

Event adlarını, payload'ları, privacy ve volume limitlerini belirt. Gerçek KPI hedeflerini veri olmadan uydurma; ölçüm planı üret.

Çıktı:

`docs/planning/03_TECHNICAL_ARCHITECTURE_OPTIONS.md`

### Aşama E - Güvenlik ve exploit tehdit modeli

Mutation RNG için özel threat model üret:

- Client'ın roll sonucunu sahte göndermesi
- Remote spam
- Luck değerini manipüle etme
- Inventory injection
- Equip edilmeyen mutation'ı gösterme
- Currency duplication
- Rejoin/save race condition
- Trading dupe
- Potion consumption replay
- Developer Product receipt duplication
- Teleport/rejoin abuse
- AFK macro ve bot davranışı
- Memory/instance exhaustion
- Oversized payload
- Invalid mutation ID
- Data migration abuse
- Admin command abuse

Her tehdit için:

- Saldırı yolu
- Etki
- Olasılık
- Önleme
- Detection/telemetry
- Test yöntemi
- Kalan risk

Çıktı:

`docs/planning/04_SECURITY_THREAT_MODEL.md`

### Aşama F - Performans bütçeleri

Özellikle mobile cihazları dikkate al:

- Aynı server'da oyuncu sayısı önerisi
- Her oyuncu için mutation instance bütçesi
- ParticleEmitter bütçesi
- Trail/Beam kullanımı
- Sound instance yönetimi
- AnimationTrack lifecycle
- Connection cleanup
- Client memory
- Server script activity
- Heartbeat/RenderStepped kullanımı
- StreamingEnabled
- LOD yaklaşımı
- Diğer oyuncuların çok nadir mutasyonlarını düşük cihazda gösterme stratejisi
- UI update frequency
- Network payload frequency ve size
- Object pooling gerekip gerekmediği

Her bütçe için ölçüm yöntemi ve 0.5 çıkış kriteri yaz.

Çıktı:

`docs/planning/05_PERFORMANCE_BUDGET.md`

### Aşama G - 0.1-0.6 roadmap oluşturma

Şimdi bağımlılık analizine dayanarak 0.1-0.5 teknik dağılımını oluştur. Bu dağılımı kullanıcıdan kopyalama; kendin tasarla.

Her sürüm için zorunlu alanlar:

1. Sürümün tek cümlelik amacı
2. Oyuncunun görebildiği sonuç
3. Kapsama giren sistemler
4. Kapsam dışı sistemler
5. Bağımlılıklar
6. Explorer/dosya değişiklikleri
7. Data schema değişiklikleri
8. Remote/network değişiklikleri
9. Server sorumlulukları
10. Client sorumlulukları
11. Placeholder presentation gereksinimleri
12. Migration gereksinimi
13. Test planı
14. Multiplayer test planı
15. Security test planı
16. Performance test planı
17. Analytics instrumentation
18. Edge cases
19. Riskler
20. Definition of Done
21. Acceptance criteria
22. Demo senaryosu
23. Rollback planı
24. Sonraki sürüme geçiş kapısı

Roadmap kuralları:

- Her sürüm sonunda proje açılabilmeli ve test edilebilmelidir.
- “Temelini atalım ama çalışmasa da olur” şeklinde yarım sistem bırakma.
- Bir sürümde değişen data schema için migration planı aynı sürümde olmalıdır.
- 0.5 sonunda core loop baştan sona çalışmalıdır.
- 0.5 sonunda final görsel asset gerekmeden closed alpha yapılabilmelidir.
- 0.6 yalnızca final presentation'dır.
- 0.6 başlamadan önce visual/audio hook contract'ları dondurulmalıdır.

0.6 roadmap'inde ayrıca şu kategorileri ayrı ayrı planla:

- Art direction bible
- Environment pass
- Mutation asset pass
- Character readability
- UI art pass
- UX polish
- Animation pass
- VFX pass
- Lighting pass
- Audio pass
- Camera/game feel pass
- Accessibility/readability pass
- Mobile/console presentation pass
- Screenshot/thumbnail readiness
- Final performance regression

Ancak 0.6 için bugün asset üretme.

Çıktı:

`docs/planning/06_VERSION_ROADMAP_0_1_TO_0_6.md`

### Aşama H - Ayrıntılı backlog ve dependency graph

Roadmap'teki işleri epics, features ve tasks olarak parçala.

Her task için:

- ID
- Başlık
- Açıklama
- Version
- Epic
- Ön koşullar
- Block ettiği işler
- Sorumlu agent rolü
- Gerekli MCP/tool erişimi
- Tahmini karmaşıklık: XS/S/M/L/XL
- Risk
- Test gereksinimi
- Acceptance criteria
- Çıktı dosyaları veya Studio yolları
- “Tek başına commit edilebilir mi?” cevabı

Takvim süresi uydurma. Saat/gün tahmini vermek yerine relative complexity ve dependency kullan.

Ayrıca Mermaid veya düz metin dependency graph üret.

Çıktılar:

- `docs/planning/07_IMPLEMENTATION_BACKLOG.md`
- `docs/planning/08_DEPENDENCY_GRAPH.md`

### Aşama I - Test master planı

Test stratejisini sistem bazında yaz:

- Luau unit-style tests
- Pure module tests
- RNG simulation
- Statistical tolerance
- Integration tests
- Studio solo playtest
- Start Server + Players multiplayer test
- Rejoin/disconnect
- DataStore fail/retry
- Data migration fixtures
- Remote abuse/fuzz
- Mobile input
- Console input
- Inventory full
- Duplicate roll
- Extremely rare result
- Equip/unequip race
- Character death/respawn
- Server shutdown
- Developer Product receipt idempotency, eğer roadmap'e dahilse
- Performance profiling
- Memory leak regression
- Visual hook smoke tests

Her test için:

- Amaç
- Setup
- Adımlar
- Beklenen sonuç
- Otomasyon seviyesi
- Hangi sürümde zorunlu olduğu
- Failure durumunda release'i bloklayıp bloklamadığı

Çıktı:

`docs/planning/09_TEST_MASTER_PLAN.md`

### Aşama J - Karar kayıtları ve açık sorular

Mimari ve ürün kararlarını ADR benzeri formatta kaydet:

- Karar
- Tarih
- Durum
- Bağlam
- Seçenekler
- Seçilen yaklaşım
- Neden
- Sonuçlar
- Geri dönüş koşulları

Açık soruları iki sınıfa ayır:

1. Kullanıcı kararı gerektiren, oyun kimliğini değiştiren sorular
2. Teknik ekip tarafından varsayımla çözülebilen sorular

Rutin teknik konularda kullanıcıya soru sorma. Makul varsayımı yap, “Assumptions” bölümünde yaz.

Çıktılar:

- `docs/planning/10_DECISION_LOG.md`
- `docs/planning/11_OPEN_QUESTIONS_AND_ASSUMPTIONS.md`

### Aşama K - Risk register

Ürün, teknik, operasyon ve scope risklerini listele:

- Risk ID
- Açıklama
- Kategori
- Olasılık
- Etki
- Severity
- Erken uyarı sinyali
- Önleme
- Contingency
- Owner role
- Hangi sürümde kapatılmalı

Özellikle değerlendir:

- Sol's RNG klonu algısı
- Yetersiz active gameplay
- Çok pahalı mutation content production
- Avatar compatibility
- Data loss
- Exploit economy
- Mobile performance
- Reveal süresinin oyuncuyu yorması
- Monetization backlash
- Trading dupe
- Scope creep
- 0.6'ya teknik borç sarkması
- Agentların eski MCP varsayımları
- AI tarafından üretilen kodun test edilmeden kabul edilmesi

Çıktı:

`docs/planning/12_RISK_REGISTER.md`

### Aşama L - Proje çalışma sözleşmesi

Proje `CLAUDE.md` dosyasını oluştur veya mevcutsa çelişkileri koruyarak güncelle. İçermesi gerekenler:

- Proje kimliği
- Mutation RNG değiştirilemez çekirdeği
- 0.1-0.5 teknik / 0.6 görsel kuralı
- Source-of-truth
- Folder/service conventions
- Naming conventions
- Luau style
- Strict type policy kararı
- Server authority
- Remote validation
- Persistence kuralları
- Test zorunlulukları
- Her değişiklik öncesi inspect kuralı
- Her değişiklik sonrası playtest kuralı
- “Çalışıyor” iddiası için kanıt kuralı
- Visual agent çağırma kuralı
- Publish yasağı
- Commit ve rollback yaklaşımı
- Plan değişikliği için decision log zorunluluğu
- Mevcut çalışan sistemi sebepsiz yeniden yazmama

Bu aşamada `CLAUDE.md` dışında gameplay dosyası değiştirme.

---

## 6. PLANIN KALİTE KONTROLÜ

Tüm belgeler üretildikten sonra ana Claude aşağıdaki denetimi yapmalıdır:

### Tutarlılık denetimi

- Roadmap ile architecture aynı sistemi tarif ediyor mu?
- Data schema roadmap'teki bütün sistemleri kapsıyor mu?
- Remote listesi threat model ile uyumlu mu?
- 0.6'ya teknik sistem sarkmış mı?
- Backlog tüm acceptance criteria'ları kapsıyor mu?
- Test planı bütün kritik riskleri test ediyor mu?
- Agent sorumlulukları çakışıyor mu?

### Scope denetimi

Her feature için sor:

- Core loop için zorunlu mu?
- 3M visit hedefiyle gerçekten ilişkili mi, yoksa süs mü?
- 0.5 öncesi gerekli mi?
- Daha küçük bir MVP ile doğrulanabilir mi?
- İçerik üretim maliyeti sürdürülebilir mi?

### Teknik borç denetimi

0.5 sonunda kalan her teknik borcu listele. Severity high veya critical olan hiçbir borç 0.6'ya taşınamaz.

### Feasibility review

Teknik agentlara ayrı ayrı şu soruları sordur ve sonuçları sentezle:

- `roblox-architect`: Mimari ve dependency dağılımı uygulanabilir mi?
- `luau-scripter`: Planlanan modüller Luau/Roblox sınırları içinde uygulanabilir mi? Kod yazmadan değerlendir.
- `luau-reviewer`: Güvenlik, exploit ve veri kaybı riskleri yeterince kapatılmış mı?
- `roblox-playtester`: Acceptance criteria ve test senaryoları gerçekten test edilebilir mi?
- `analytics`: Kendi gerçek rolüyle uyumluysa plan/pipeline kalite açıklarını değerlendir; oyun analitiği agentı değilse bunu açıkça belirt.

Agentlar birbirlerinin belgelerini değiştirmemeli; yorum üretmeli. Ana Claude çelişkileri çözüp final planı güncellemelidir.

Çıktı:

`docs/planning/13_PLAN_VALIDATION_REPORT.md`

---

## 7. PLANLAMA DOSYA İNDEKSİ

Son olarak şu dosyayı oluştur:

`docs/planning/README.md`

İçeriği:

- Planlama belgelerinin listesi
- Her belgenin amacı
- Okuma sırası
- Güncel kararların özeti
- Current version: Planning / Pre-0.1
- Son güncelleme tarihi
- Planın onay durumu
- İlk implementasyon task'ı
- Kullanıcı onayı olmadan implementation başlamaması uyarısı

---

## 8. ÇIKTI BİÇİMİ VE DİL

- Planlama belgelerini Türkçe yaz.
- Script, module, folder, service, variable, function, RemoteEvent ve data field adlarını İngilizce yaz.
- Belirsiz ifadeler kullanma: “gerekirse”, “belki”, “vb.” ifadelerini mümkün olduğunca karar ve koşula dönüştür.
- Kanıtlanmamış iddiayı gerçek gibi yazma.
- Gerçek zaman tahmini verme.
- Her teknik karar için gerekçe ver.
- Her risk için mitigation ver.
- Her sürüm için net Definition of Done ver.
- Her sistemin owner/source-of-truth'unu belirt.
- Planı gereksiz enterprise jargonuyla şişirme; küçük ekip tarafından uygulanabilir tut.

---

## 9. SON CEVAPTA İSTENEN ÖZET

Dosyaları oluşturduktan sonra yalnızca şu özeti ver:

1. MCP bağlantı durumu
2. Mevcut projenin durumu
3. Oluşturulan planlama dosyaları
4. Önerilen 0.1-0.5 sürüm başlıklarının tek satırlık özeti
5. 0.6'nın kesin sınırı
6. En yüksek beş risk
7. İlk implementation task'ı
8. Kullanıcıdan karar gerektiren gerçekten kritik sorular
9. “Implementation başlamadı” doğrulaması

Planlama bitmeden gameplay implementasyonuna başlama. Plan tamamlandıktan sonra kullanıcı açıkça onay vermeden 0.1 implementasyonuna geçme.
