# Mutation RNG — Planlama Belgeleri İndeksi

> **ARŞİV (ADR-017, 2026-07-20):** Bu klasördeki tüm belgeler (bu dosya dahil) varsayılan
> olarak oturum başında OKUNMAZ. Güncel görev bağlamı: NotebookLM'in sürüm talimatı +
> `docs/state/CURRENT_STATE.json`. Buradaki belgeler yalnız kullanıcı açıkça isterse veya
> somut bir çelişki çözülmesi gerekiyorsa açılır. Silinmedi, yalnız okuma kapsamı dışında.

**Current version: Planning / Pre-0.1 → 0.1 hazırlık (MRNG-001/002 yetkili)**
Son güncelleme: 2026-07-20
Onay durumu: **PLAN ONAYLANDI (2026-07-20)** — kullanıcı planlama paketini ve validation sonuçlarını genel olarak onayladı; S-1/S-2/S-4/S-6 karara bağlandı (ADR-011..014). Şimdilik yalnızca MRNG-001 ve MRNG-002 için implementasyon yetkisi verildi; gameplay implementasyonu bu ikisi doğrulanmadan başlamaz.

## Belgeler ve Okuma Sırası

| # | Dosya | Amaç |
|---|---|---|
| 1 | `00_ENVIRONMENT_AND_CONNECTION_REPORT.md` | Ortam, git, MCP bağlantı doğrulaması (kanıtlı) |
| 2 | `01_CURRENT_PROJECT_AUDIT.md` | Mevcut place denetimi (boş Baseplate tespiti) |
| 3 | `AGENT_AUDIT.md` | 13 ClaudeBlox agent dosyasının denetimi ve kullanım kararları |
| 4 | `02_GAME_DESIGN_FOUNDATION.md` | Core fantasy, loop, meta, RNG etiği, sosyal, monetization ilkeleri |
| 5 | `03_TECHNICAL_ARCHITECTURE_OPTIONS.md` | D1-D10 mimari analiz ve seçimler (feasibility düzeltmeleri işlenmiş) |
| 6 | `04_SECURITY_THREAT_MODEL.md` | T-01..T-23 tehdit modeli + kapatma takvimi |
| 7 | `05_PERFORMANCE_BUDGET.md` | Mobile-first bütçeler + ölçüm yöntemleri |
| 8 | `06_VERSION_ROADMAP_0_1_TO_0_6.md` | Sürüm planı, DoD'ler, 0.6 sınırı |
| 9 | `07_IMPLEMENTATION_BACKLOG.md` | MRNG-xxx task'ları (epic/bağımlılık/karmaşıklık) |
| 10 | `08_DEPENDENCY_GRAPH.md` | Mermaid grafik + kritik yol |
| 11 | `09_TEST_MASTER_PLAN.md` | Test paketleri, blocker kuralları |
| 12 | `10_DECISION_LOG.md` | ADR-001..010 |
| 13 | `11_OPEN_QUESTIONS_AND_ASSUMPTIONS.md` | Kullanıcı soruları (S-1..S-6) + varsayımlar (V-1..V-10) |
| 14 | `12_RISK_REGISTER.md` | R-01..R-17 |
| 15 | `13_PLAN_VALIDATION_REPORT.md` | Tutarlılık/scope/borç denetimi + 5 agent feasibility sentezi |
| 16 | `14_ART_DIRECTION_BIBLE.md` | MRNG-060: 0.6 görsel yön sözleşmesi (palet, materyal, rarity kodu, UI sistemi) — kullanıcı onayı bekliyor |

## Güncel Kararların Özeti

- Hibrit slot mutation modeli + nadir FullForm; kozmetik-öncelikli, kontrollü gameplay etkisi ancak yeni ADR ile (ADR-002 — **KABUL, revize**)
- R15 + yıkıcı olmayan, SERVER-SIDE uygulanan görsel katman (ADR-003)
- Git `src/` = kod source-of-truth, place = world; hibrit senkron (ADR-001)
- ProfileStore persistence + read-only/karantina/seri kuyruk (ADR-004)
- İki aşamalı tamsayı-weight RNG; gösterilen odds = gerçek odds, istisnasız (ADR-005)
- Trading 0.x'te yok (ADR-007)
- Monetization: P2W'ye açık, kalıcı Luck satışı ONAYLI, tüm değerler config-driven, receipt idempotency zorunlu (ADR-011 — ADR-008'in yerine)
- Publish: MRNG-001/002 sonrası geliştirme/test amaçlı, kullanıcı talimatıyla; public release yok (ADR-012)
- GitHub: `MutationRNG` private (ADR-013); NotebookLM + `docs/handoffs/CURRENT_HANDOFF.md` devir sistemi (ADR-014)
- 0.1-0.5 teknik / 0.6 presentation; görsel agent kilidi (ADR-009)

## İlk İmplementasyon Task'ı

**MRNG-001**: Git repo + `.gitignore` + `src/`, `tools/`, `builds/` yapısı + ilk commit. (Ardından MRNG-002 deploy akışı — tüm kod işlerinin ön koşulu.)

## Uyarı

Bu plan onaylanmadan: gameplay kodu yazılmaz, Studio objesi eklenmez/silinmez, UI/map/VFX/ses üretilmez, DataStore'a veri yazılmaz, oyun publish edilmez, GamePass/Developer Product oluşturulmaz.
