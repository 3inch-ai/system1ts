#!/usr/bin/env bash
# ADRの必須セクションとTODOの残存を検証する。
#   scripts/adr-check.sh [file...]   # 引数なし = ステージ済みのADRを対象。--all で全ADR。
# 終了コード: 0=合格 / 1=未記入あり
set -euo pipefail

root=$(git rev-parse --show-toplevel)
cd "$root"

files=()
case "${1:-}" in
  --all) files=($(ls docs/adr/*.md 2>/dev/null | grep -E '/[0-9]{4}-' || true)) ;;
  "")    files=($(git -c core.quotepath=false diff --cached --name-only --diff-filter=AM 2>/dev/null | grep -E '^docs/adr/[0-9]{4}-.*\.md$' || true)) ;;
  *)     files=("$@") ;;
esac

if [ ${#files[@]} -eq 0 ]; then
  echo "adr-check: 対象のADRがありません"
  exit 0
fi

sections="背景・経緯|決めたこと|理由|変えたファイルと、それぞれの意図"
rc=docs/adr/.adrrc
if [ -f "$rc" ]; then
  cfg=$(sed -n 's/^sections=//p' "$rc" | head -1)
  [ -n "$cfg" ] && sections="$cfg"
fi

fail=0
for f in "${files[@]}"; do
  [ -f "$f" ] || continue
  missing=""

  for heading in $(printf '%s' "$sections" | tr '|' '\n'); do
    if ! grep -q "^## ${heading}" "$f"; then
      missing="$missing ${heading}(見出し無し)"
      continue
    fi
    # 見出し直後〜次の見出しまでに、意味のある本文があるか
    body=$(awk -v h="## ${heading}" '
      $0 ~ "^"h { inside=1; next }
      inside && /^## / { exit }
      inside { print }
    ' "$f" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | grep -v '^$' | grep -v '^|[-: |]*|$' || true)
    if [ -z "$body" ]; then
      missing="$missing ${heading}(本文無し)"
    fi
  done

  if grep -q '<!--[[:space:]]*TODO' "$f"; then
    missing="$missing 未記入のTODOマーカー"
  fi

  if [ -n "$missing" ]; then
    echo "adr-check: NG $f —$missing"
    fail=1
  else
    echo "adr-check: OK $f"
  fi
done

if [ $fail -ne 0 ]; then
  echo
  echo "必須セクション（$sections）を埋め、TODOマーカーを消してから再実行してください。"
  echo "ルール: docs/adr/README.md"
fi
exit $fail
