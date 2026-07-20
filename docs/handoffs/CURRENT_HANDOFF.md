# CURRENT_HANDOFF — İnsan-Okur İndeks / Kurtarma Özeti

> **ADR-016:** Bu dosya Claude için zorunlu başlangıç okuması DEĞİLDİR ve büyüyen hafıza
> dosyası olarak kullanılmaz. Yalnızca insan tarafından okunabilir indeks + kurtarma özetidir.
> Makine-okunur durum: `docs/state/PROJECT_STATE.json`. Task bağlamı: NotebookLM execution
> packet'ı. Teknik gerçeklik kaynağı: repository + commit geçmişi + test sonuçları.

## Durum Göstergesi

| Alan | Değer |
|---|---|
| Sürüm | 0.1 çekirdek döngü TAMAMLANDI (MRNG-001..013) — kullanıcı QA'sı bekliyor |
| Son tamamlanan task | MRNG-006..013 (RNGEngine/RollService/UI/RollZone/DevTools/araçlar) — 2026-07-20 |
| Sonraki task | 0.1 QA turu → MRNG-020 (0.2 persistence) veya kullanıcı geri bildirimine göre düzeltmeler |
| Son commit | bkz. `git log --oneline -1` (bu dosyanın commit'i) |
| Remote | https://github.com/extnfc0/MutationRNG (private) |
| Place yedeği | `builds/Place1_pre_0_1.rbxl` (SHA256 BD7DB2CB...75DEB9) |
| PlaceId / publish | 0 / publish edilmedi; DataStore'a yazım yok |
| Studio↔repo senkron | SENKRON (Studio'da kalıcı script yok) |

## Completion Report'lar (write-only; NotebookLM'e işlenir)

- `docs/handoffs/MRNG-001_COMPLETION.md`
- `docs/handoffs/MRNG-002_COMPLETION.md`
- `docs/handoffs/MRNG-003_COMPLETION.md`
- `docs/handoffs/MRNG-004_COMPLETION.md`
- `docs/handoffs/MRNG-005_COMPLETION.md`
- `docs/handoffs/0.1_CORE_LOOP_COMPLETION.md` (MRNG-006..013 konsolide rapor — yeni otonom protokol)

## NotebookLM Kaynak Senkron Listesi

Not defteri: "Mutation RNG - Master Plan" (id: 9bdffb2e-6d36-43f4-a1e8-aa97b33b24c0)

| Kaynak | Yüklenen sürüm |
|---|---|
| CLAUDE.md | 2026-07-20 (ADR-016 sonrası güncel sürüm yüklendi) |
| docs/planning/README.md | 2026-07-20 |
| 03_TECHNICAL_ARCHITECTURE_OPTIONS.md | 2026-07-20 |
| 06_VERSION_ROADMAP_0_1_TO_0_6.md | 2026-07-20 |
| 07_IMPLEMENTATION_BACKLOG.md | 2026-07-20 |
| 10_DECISION_LOG.md | 2026-07-20 (ADR-016 sonrası güncel sürüm yüklendi) |
| PROJECT_STATE.json | 2026-07-20 (text kaynağı olarak) |
| 12_RISK_REGISTER.md | 2026-07-20 |
| 13_PLAN_VALIDATION_REPORT.md | 2026-07-20 |
| MRNG-001_COMPLETION.md | 2026-07-20 |
| MRNG-002_COMPLETION.md | 2026-07-20 |

Senkron kuralı: bir belge değiştiğinde eski kaynak silinip yenisi yüklenir; her milestone'da bu tablo güncellenir.
