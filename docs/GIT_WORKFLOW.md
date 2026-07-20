# Git Workflow ve Branch Stratejisi (ADR-013)

## Depo

- GitHub: `MutationRNG` — **private**.
- Varsayılan branch: `main`.

## Branch Stratejisi

Solo geliştirme + Claude Code akışı için minimal model:

- **`main`** — tek kalıcı branch. Her zaman "son doğrulanmış durum"u temsil eder.
- **`feature/mrng-xxx`** — riskli veya deneysel işler için kısa ömürlü branch (isteğe bağlı).
  İş doğrulanınca `main`'e merge edilir ve branch silinir. Küçük/güvenli task'lar doğrudan
  `main` üzerinde çalışılabilir.
- Uzun ömürlü develop/release branch'i YOK — tek geliştirici için gereksiz yük.

## Commit Disiplini

- Commit zamanları: **sürüm kapıları** ve **task tamamları** (CLAUDE.md). Ara güvenlik
  commit'leri serbesttir ama task tamamı commit'i net mesajla atılır.
- Mesaj formatı: `MRNG-xxx: kısa açıklama` (task dışı işlerde `docs:`, `tools:`, `fix:` önekleri).
- "Tamamlandı" commit'i ancak ilgili doğrulama/test kanıtı varken atılır (R-12 kanıt kuralı).

## Sürüm Kapısı Ritüeli

1. Sürüm DoD testleri yeşil (bkz. `docs/planning/09_TEST_MASTER_PLAN.md`).
2. Studio kapatılır → `tools\backup-place.ps1 -Label vX_Y` ile place yedeği (`builds/Place1_vX_Y.rbxl`).
3. `docs/handoffs/CURRENT_HANDOFF.md` güncellenir.
4. Commit + `git tag vX.Y` + push (`git push --follow-tags`).

## Rollback

- **Kod:** `git revert <commit>` → `docs/DEPLOY.md` akışıyla yeniden deploy. `reset --hard` KULLANILMAZ (push edilmiş geçmiş yeniden yazılmaz).
- **World:** Studio kapalıyken son `builds/Place1_vX_Y.rbxl` kopyası `Place1.rbxl` üzerine geri alınır (önce mevcut bozuk dosyanın da `builds/` altına `_broken` etiketiyle kopyası alınır).

## Git'e Girmeyenler

- `builds/`, `*.rbxl`, `*.rbxl.lock` (world binary'leri — ADR-001).
- `cookies.txt`, `.env*`, `.claude/settings.local.json` (gizli/yerel).
