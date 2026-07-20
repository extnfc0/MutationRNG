# CURRENT_HANDOFF — İnsan-Okur İndeks / Kurtarma Özeti (ARŞİV)

> **ADR-017 (2026-07-20):** Bu dosya ve `docs/handoffs/*_COMPLETION.md` dosyalarının TAMAMI
> ARŞİV statüsündedir — oturum başında varsayılan olarak OKUNMAZ. Güncel makine-okunur durum:
> `docs/state/CURRENT_STATE.json` (20-40 satır). Güncel görev bağlamı: NotebookLM'in sürüm
> talimatı. Teknik gerçeklik kaynağı: repository + commit geçmişi + test sonuçları. Bu dosya
> yalnız kullanıcı açıkça isterse veya somut bir çelişki çözülmesi gerekiyorsa açılır.

## Completion Report'lar (ARŞİV — write-only geçmiş kayıt, varsayılan okunmaz)

- `docs/handoffs/MRNG-001_COMPLETION.md` .. `MRNG-005_COMPLETION.md`
- `docs/handoffs/0.1_CORE_LOOP_COMPLETION.md`
- `docs/handoffs/0.2_PRE_PUBLISH_COMPLETION.md`
- `docs/handoffs/0.2_REAL_DATASTORE_TESTS_COMPLETION.md`
- `docs/handoffs/0.2_INVENTORY_EQUIP_COMPLETION.md`

ADR-017 sonrası: sürüm içi görevlerde artık ayrı completion report yazılmaz; yalnız sürüm
sonunda tek konsolide `0.X_COMPLETION.md` üretilir. Güncel durum için bu listeyi değil
`docs/state/CURRENT_STATE.json`'ı oku.

## NotebookLM Kanonik Kaynak Listesi (ADR-017 sonrası, minimum set)

Not defteri: "Mutation RNG - Master Plan" (id: 9bdffb2e-6d36-43f4-a1e8-aa97b33b24c0)

| Kaynak | Rol |
|---|---|
| CLAUDE.md | Bağlayıcı çalışma sözleşmesi (ADR-017 dahil güncel) |
| CURRENT_STATE.json | Güncel makine-okunur durum (her önemli değişiklikte yeniden yüklenir) |
| 10_DECISION_LOG.md | Tüm ADR'ler (kararların tek kaynağı) |
| 06_VERSION_ROADMAP_0_1_TO_0_6.md | Sürüm kapsamı/DoD |
| 07_IMPLEMENTATION_BACKLOG.md | Sürüm-içi görev havuzu |
| 12_RISK_REGISTER.md | Açık riskler |
| Sürüm sonu QA özeti (metin kaynağı) | Ham konuşma değil, özetlenmiş QA sonucu — her sürüm sonunda eklenir |

Bunların dışındaki eski kaynaklar (05, 07 dışı diğer planning dosyaları, tekil
MRNG-XXX_COMPLETION.md'ler, eski PROJECT_STATE.json sürümleri) NotebookLM'de tarihsel referans
olarak kalabilir ama artık aktif senkron edilmez; her sürüm sonunda yalnız CURRENT_STATE.json
ve 10_DECISION_LOG.md (yeni ADR varsa) + QA özeti güncellenir.
