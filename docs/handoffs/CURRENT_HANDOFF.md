# CURRENT_HANDOFF — NotebookLM Ingestion Index + Task Durum Göstergesi

> **ADR-015:** Bu dosya Claude için zorunlu başlangıç okuması DEĞİLDİR. Yalnızca (a) NotebookLM
> kaynak senkron listesi, (b) güncel task durum göstergesi ve (c) acil kurtarma/audit girişidir.
> Task bağlamı NotebookLM execution packet'ından alınır.

## Durum Göstergesi

| Alan | Değer |
|---|---|
| Sürüm | Pre-0.1 (altyapı tamam; gameplay yetkisi yok) |
| Son tamamlanan task | MRNG-002 (öncesinde MRNG-001) — 2026-07-20 |
| Sonraki task | MRNG-003 — **kullanıcı yetkisi ve NotebookLM execution packet'ı bekliyor** |
| Son commit | bkz. `git log --oneline -1` (bu dosyanın commit'i) |
| Remote | https://github.com/extnfc0/MutationRNG (private) |
| Place yedeği | `builds/Place1_pre_0_1.rbxl` (SHA256 BD7DB2CB...75DEB9) |
| PlaceId / publish | 0 / publish edilmedi; DataStore'a yazım yok |
| Studio↔repo senkron | SENKRON (Studio'da kalıcı script yok) |

## Completion Report'lar (write-only; NotebookLM'e işlenir)

- `docs/handoffs/MRNG-001_COMPLETION.md`
- `docs/handoffs/MRNG-002_COMPLETION.md`

## NotebookLM Kaynak Senkron Listesi

Not defteri: "Mutation RNG - Master Plan" (id: 9bdffb2e-6d36-43f4-a1e8-aa97b33b24c0)

| Kaynak | Yüklenen sürüm |
|---|---|
| CLAUDE.md | 2026-07-20 (ADR-015 sonrası güncel sürüm yüklendi) |
| docs/planning/README.md | 2026-07-20 |
| 03_TECHNICAL_ARCHITECTURE_OPTIONS.md | 2026-07-20 |
| 06_VERSION_ROADMAP_0_1_TO_0_6.md | 2026-07-20 |
| 07_IMPLEMENTATION_BACKLOG.md | 2026-07-20 |
| 10_DECISION_LOG.md | 2026-07-20 (ADR-015 sonrası güncel sürüm yüklendi) |
| 12_RISK_REGISTER.md | 2026-07-20 |
| 13_PLAN_VALIDATION_REPORT.md | 2026-07-20 |
| MRNG-001_COMPLETION.md | 2026-07-20 |
| MRNG-002_COMPLETION.md | 2026-07-20 |

Senkron kuralı: bir belge değiştiğinde eski kaynak silinip yenisi yüklenir; her milestone'da bu tablo güncellenir.
