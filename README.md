# Mutation RNG

Roblox RNG/collection/progression oyunu. Statü: **Pre-0.1** (altyapı kurulumu — MRNG-001/002).

## Depo Yapısı

| Yol | İçerik | Source of truth |
|---|---|---|
| `src/` | Tüm Luau kaynak kodu (`--!strict`) | **Git** — Studio'daki script'ler elle düzenlenmez (ADR-001) |
| `docs/planning/` | Planlama paketi, ADR'ler, threat model, backlog | Git |
| `docs/handoffs/CURRENT_HANDOFF.md` | Kanonik devir belgesi (her milestone güncellenir) | Git |
| `tools/` | Yedekleme/doğrulama scriptleri | Git |
| `builds/` | Place yedekleri (`Place1_vX_Y.rbxl`) | **Git DIŞI** (.gitignore) |
| `Place1.rbxl` | World source of truth (git dışı, yerel + `builds/` yedekleri) | Place dosyası |

## Başlarken

1. `CLAUDE.md` — proje sözleşmesi (değiştirilemez kurallar).
2. `docs/handoffs/CURRENT_HANDOFF.md` — güncel durum ve sonraki task.
3. `docs/GIT_WORKFLOW.md` — branch stratejisi ve commit disiplini.
4. `docs/DEPLOY.md` — build/deploy akışı (src → Studio, MCP).

## Kritik Kurallar (özet)

- Gösterilen odds = gerçek odds, istisnasız (ADR-005).
- Server authority: RNG, bakiye, envanter, equip, monetization kararları yalnız server'da.
- 0.1–0.5 teknik geliştirme (placeholder görsel); 0.6 yalnızca final presentation (ADR-009).
- Publish ve GamePass/Developer Product oluşturma yalnızca kullanıcının açık talimatıyla (ADR-012).
