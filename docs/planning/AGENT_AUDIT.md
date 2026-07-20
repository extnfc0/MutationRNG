# Agent Denetim Raporu (ClaudeBlox Aktarımı → Mutation RNG)

Tarih: 2026-07-20
Kapsam: `.claude/agents/technical/` (6 dosya) + `.claude/agents/visual/` (7 dosya). Tüm frontmatter'lar okundu; gövdeler kritik bölüm okumaları ve dosya geneli taramalarla denetlendi. Hiçbir agent dosyası değiştirilmedi.

## 1. Frontmatter ve İsim Benzersizliği

- Frontmatter'ı olan 12 agent'ın `name` değerleri benzersiz ve dosya adlarıyla tutarlı. Duplicate yok.
- Model: tümü `opus`, yalnızca `showcase-photographer` `sonnet`.
- `tools` alanını yalnızca `analytics` kısıtlamış (`[Read, Write, Glob, Grep, Task]`); diğerleri tüm araçlara erişiyor. `art-director` "read-only" iddiasına rağmen yazma araçlarına sahip — uyarlamada araç kısıtı eklenmeli.
- **`technical/general-purpose-luau-notes.md` bir agent değildir**: frontmatter yok, agent olarak kayıt olmuyor. Referans belgesidir; `docs/` altına taşınması önerilir.

## 2. MCP Araç Adı Uyumsuzlukları (tümü ESKİ "Official Roblox MCP" varsayımı)

Bağlı sunucu: **`Roblox_Studio` (Studio MCP Proxy)** — `mcp__Roblox_Studio__execute_luau`, `script_read`, `script_grep`, `multi_edit`, `screen_capture`, `insert_asset` vb.

| Eski/geçersiz referans | Doğru karşılık | Etkilenen dosyalar |
|---|---|---|
| `mcp__roblox-studio__run_code` | `mcp__Roblox_Studio__execute_luau` | luau-reviewer (25 ref), roblox-playtester, luau-scripter, tüm visual agentlar, general-purpose-luau-notes |
| `mcp__roblox-studio__insert_model` | `mcp__Roblox_Studio__insert_asset` | roblox-playtester.md:91 |
| "Sunucuda yalnızca 2 metod var" iddiası | Proxy'de 25+ araç var (script_read/script_grep varken Lua ile parçalı kaynak okuma verimsiz) | roblox-playtester.md:88-91, luau-reviewer.md:60-100 |
| `/screenshot` slash komutu | `mcp__Roblox_Studio__screen_capture` | world-builder.md:49, lighting-director.md:61, art-director.md:53 |
| `python .../screenshot_game.py`, `write_thought.py` | Mevcut değil | showcase-photographer.md:183+, lighting-director.md:62 |
| `tools: [... Task]` + `ai-developer` çağrısı | Subagent aracı bu oturumda `Agent`; `ai-developer` agent'ı bu projede yok | analytics.md:5, 205, 233 |

## 3. ClaudeBlox'a Özel Varsayımlar

- **Sabit yollar** (`C:/claudeblox/...`): analytics (patterns/changelog/state.json/logs — tüm iş akışı), roblox-playtester (architecture.md keşfi; bulunamazsa genel teste düşüyor), luau-scripter (**zorunlu altyapı**: `GameStateBridge.lua`, `AgentControl.lua`, `EditorLighting.lua`, `FirstPersonCamera.lua` şablonları — bu makinede yok), showcase-photographer (screenshots klasörleri), world-builder/lighting-director (EditorLighting, write_thought.py).
- **Var olmayan pipeline ajanları**: `Game Master`, `ai-developer`, `computer-player`, `set-dresser`, `interior-designer`, `story-teller`, `enemy-designer`. En ağır bağımlılar: analytics (varoluş amacı), art-director (düzeltme notlarını bu ajanlara etiketliyor), luau-scripter (computer-player altyapısı kuruyor).
- **Tür varsayımı**: promptlar kat-bazlı korku/macera oyunlarına kalibre (Flashlight/GameStateBridge yoksa CRITICAL, FirstPersonCamera, floor-transition denetimleri). Mutation RNG'de bu kontroller **yanlış CRITICAL bulgular** üretir. RemoteEvent güvenliği, DataStore bütünlüğü, connection leak bilgisi ise tür bağımsız ve değerlidir.
- **Publish/tanıtım akışı**: showcase-photographer'ın Twitter pipeline'ı ve analytics'in cycle/changelog mekaniği bu projede yok. `roblox-publisher` adında bir agent kurulu DEĞİL; kurulsa dahi kullanıcı açıkça publish talimatı vermeden çağrılmayacak.

## 4. `analytics` Rol Sınıflandırması

`analytics` **oyun içi ürün analitiği agent'ı DEĞİLDİR.** Gerçek rolü: ClaudeBlox pipeline'ının meta-kalite denetçisi — cycle loglarını okuyup agent promptlarına düzeltme siparişi veren "immune system". Oyun telemetrisi (funnel, retention, event) ile ilgisi yoktur. Mutation RNG'nin oyun analitiği planı `03_TECHNICAL_ARCHITECTURE_OPTIONS.md §D10`'da ana Claude tarafından tasarlanmıştır.

## 5. Agent Bazlı Kararlar

| Agent | Dosya | Karar | Gerekçe / Yapılacak |
|---|---|---|---|
| roblox-architect | technical/roblox-architect.md | **Küçük uyarlama gerekli** | MCP kullanmıyor; hayalet ajan referansları ve ClaudeBlox teslim formatı temizlenmeli. Tasarım metodolojisi kullanılabilir. Planlamada feasibility için kullanılabilir. |
| luau-reviewer | technical/luau-reviewer.md | **Küçük uyarlama gerekli** | `run_code`→`execute_luau`/`script_read`; "MANDATORY SCRIPTS" (GameStateBridge/Flashlight=CRITICAL) tablosu ve NarrativeEngine/UIAnimations istisnaları kaldırılmalı. İnceleme bilgisi sağlam. |
| luau-scripter | technical/luau-scripter.md | **Büyük uyarlama gerekli** | Zorunlu altyapı adımı var olmayan `C:/claudeblox/scripts/*.lua` şablonlarına ve computer-player'a bağlı; korku varsayımları gömülü. Kurulum akışı Mutation RNG mimarisine göre yeniden yazılmalı. Uyarlanana kadar implementasyonda kullanılmamalı. |
| roblox-playtester | technical/roblox-playtester.md | **Küçük uyarlama gerekli** | Mimari doküman yolları `docs/planning/`e, araç adları proxy'ye güncellenmeli; doküman yoksa genel yapısal teste düşmesi tolere edilebilir. |
| analytics | technical/analytics.md | **Bu projede kullanılmamalı** | Tamamı ClaudeBlox cycle altyapısına (patterns.md, state.json, ai-developer, Game Master STEP'leri) bağımlı; karşılığı yok. Kullanımı "uyarlama" değil yeniden yazım gerektirir. |
| (agent değil) | technical/general-purpose-luau-notes.md | **Agent olarak kullanılamaz** | Frontmatter yok. Referans belge olarak saklanabilir; agents klasöründen çıkarılması önerilir. |
| world-builder | visual/world-builder.md | **Küçük uyarlama gerekli** | `run_code`, `/screenshot`, EditorLighting yolu, set-dresser/enemy-designer referansları. **Sınıflandırma kararı**: 0.1-0.5'te placeholder map basit tutulacağından ana Claude/luau-scripter yeterli; world-builder final environment için 0.6'da devreye girer → `visual/` altında kalması DOĞRU. |
| lighting-director | visual/lighting-director.md | **Küçük uyarlama gerekli** | `run_code`, `/screenshot`, `write_thought.py`. Hard-limit tablosu değerli. 0.6'dan önce çağrılamaz. |
| vfx-designer | visual/vfx-designer.md | **Küçük uyarlama gerekli** | `run_code`, set-dresser/Game Master referansları. 0.6'dan önce çağrılamaz. |
| sound-designer | visual/sound-designer.md | **Küçük uyarlama gerekli** | `run_code`, set-dresser/computer-player referansları. 0.6'dan önce çağrılamaz. |
| ui-designer | visual/ui-designer.md | **Küçük uyarlama gerekli** | `run_code`. "Yalnızca görsel özellik değiştirir" sınırı bu projede de geçerli güvence. 0.6'dan önce çağrılamaz. |
| art-director | visual/art-director.md | **Küçük uyarlama gerekli** | Read-only doğası uygun; düzeltme notu etiket şeması bu projenin kadrosuna eşlenmeli; araç kısıtı eklenmeli. 0.6'dan önce çağrılamaz. |
| showcase-photographer | visual/showcase-photographer.md | **Büyük uyarlama gerekli** | Akışın tamamı var olmayan `screenshot_game.py` + `C:/claudeblox/screenshots/` + Twitter pipeline'ına bağlı. `screen_capture`/`store_image` ile yeniden yazılırsa 0.6 sonunda kullanılabilir. |

## 6. Planlama Dönemi Kullanım Politikası

- Teknik agentlar (roblox-architect, luau-reviewer, roblox-playtester) yalnızca **analiz/feasibility yorumu** için çağrılabilir; Studio'yu ve dosyaları DEĞİŞTİREMEZLER.
- luau-scripter büyük uyarlama tamamlanana kadar implementasyonda kullanılmaz; feasibility yorumu için "kod yazma, değerlendir" talimatıyla çağrılabilir.
- Görsel agentlar 0.6 başlayana kadar HİÇBİR amaçla üretim yapamaz (kural `CLAUDE.md`'ye yazıldı).
- `computer-player` benzeri Python bridge gerektiren hiçbir agent kurulu değil; kurulmadan ve bağımlılıkları doğrulanmadan kullanılmayacak.
