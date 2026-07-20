# 01 — Mevcut Proje Denetimi

Tarih: 2026-07-20
Yöntem: MCP `execute_luau` ile tüm DataModel tarandı (1645 descendant). Repo dosya sistemi Glob/Read ile tarandı. Aşağıdaki her iddia bu sorguların çıktısına dayanır.

## 1. Explorer Hiyerarşisi (kanıtlı envanter)

| Servis | İçerik | Değerlendirme |
|---|---|---|
| Workspace | `Camera`, `Baseplate` (Part, 1 desc), `Terrain` (boş), `SpawnLocation` | Standart Baseplate şablonu |
| ReplicatedStorage | BOŞ | — |
| ReplicatedFirst | BOŞ | — |
| ServerScriptService | BOŞ | — |
| ServerStorage | BOŞ | — |
| StarterGui | BOŞ | — |
| StarterPack | BOŞ | — |
| StarterPlayer | Yalnızca boş `StarterPlayerScripts` + `StarterCharacterScripts` | — |
| SoundService | BOŞ | — |
| Lighting | `Sky`, `SunRays`, `Atmosphere`, `Bloom`, `DepthOfField` (şablon varsayılanları) | 0.6'ya kadar dokunulmayacak |
| TextChatService | 4 varsayılan konfigürasyon objesi | Varsayılan |
| Teams | BOŞ | — |

## 2. Sistem Envanteri

- **Script**: 0 (Script/LocalScript/ModuleScript hiç yok)
- **RemoteEvent/RemoteFunction/BindableEvent/BindableFunction**: 0
- **Oyun içi CollectionService tag'i**: 0 — sorguda dönen 4 tag (`data-testid=...`, `size-full`, `TagEditorTagContainer`, `gui-object-defaults`) Studio iç arayüz artefaktıdır, oyuna ait değildir
- **PhysicsService collision group**: sorgulanmadı (script/obje olmadığı için kullanım imkânsız; 0.1'de varsayılan grup doğrulanacak)
- **DataStore / MemoryStore / Marketplace / Analytics kullanımı**: kod olmadığından YOK; PlaceId=0 olduğundan DataStore API'si zaten çalışamaz (publish gerektirir)
- **RNG / inventory / data / UI / character / mutation kodu**: YOK
- **Hardcoded content, test/debug scripti, duplicate/conflict objesi**: YOK

## 3. Sonuç Kararları

| Öğe | Karar | Gerekçe |
|---|---|---|
| Baseplate + SpawnLocation | KORUNMALI (0.1'de placeholder zemin olarak) | Çalışan spawn akışı; değiştirme maliyeti sıfır |
| Lighting şablon stack'i | KORUNMALI, 0.6'ya kadar dokunulmaz | Görsel iş 0.6'nın alanı |
| Terrain (boş) | KORUNMALI | Boş; risk yok |
| TextChatService varsayılanları | KORUNMALI | Rare-roll duyuruları 0.3'te bu sistemin üstüne kurulacak |
| Diğer her şey | SIFIRDAN İNŞA | Mevcut kod yok |

## 4. Kritik Çıkarımlar

1. **Yeniden yazma / migration yükü yok.** "Mevcut çalışan sistemi yeniden yazmama" kuralının bu projede henüz bir nesnesi yok; kural gelecekteki sürümler arası geçerli olacak.
2. **PlaceId=0**: DataStore, TeleportService ve publish'e bağlı her API çalışmaz. 0.2 (persistence) başlamadan place'in kullanıcı tarafından bir kez publish edilmesi ZORUNLU ön koşuldur (publish kararı ve işlemi kullanıcıya aittir — plan yalnızca ihtiyacı kaydeder; bkz. `11_OPEN_QUESTIONS_AND_ASSUMPTIONS.md` S-1).
3. **Source of truth şu an fiilen `Place1.rbxl`**: tek kopya, versiyonsuz, binary. Veri kaybı riski yüksek (bkz. `12_RISK_REGISTER.md` R-14). Git kurulumu onay sonrası ilk iş.
4. `Place1.rbxl.lock` dosyası Studio'nun açık olduğunu doğruluyor; place dosyası Studio açıkken kopyalanarak yedeklenmemeli (bozuk kopya riski) — yedekler Studio "Save As" veya kapalıyken alınacak.
