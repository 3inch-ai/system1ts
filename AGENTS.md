# AGENTS.md

## コミットとADR

- コミット1回につきADRを1本 `docs/adr/NNNN-slug.md` に残す（背景・経緯 / 決定 / 理由 / 変えたファイルの意図）。
- 起票 `scripts/adr-new.sh "<変更を一文で>"`、検証 `scripts/adr-check.sh`。`.githooks/prepare-commit-msg` が未記入のコミットを止める。
- 初回のみ `git config core.hooksPath .githooks`。ルール全文: `docs/adr/README.md`
