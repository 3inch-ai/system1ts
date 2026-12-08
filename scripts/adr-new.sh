#!/usr/bin/env bash
# 変更内容からADRの下書きを作る。
#   scripts/adr-new.sh "<変更を一文で>"
# 出力: docs/adr/NNNN-slug.md （ステージ済みの変更、無ければ作業ツリーの変更を一覧に入れる）
set -euo pipefail

root=$(git rev-parse --show-toplevel)
cd "$root"

dir=docs/adr
tpl=docs/adr/TEMPLATE.md
if [ -f "$dir/.adrrc" ]; then
  cfg=$(sed -n 's/^template=//p' "$dir/.adrrc" | head -1)
  [ -n "$cfg" ] && tpl="$dir/$cfg"
fi
template="$tpl"

title=${1:-}
if [ -z "$title" ]; then
  echo "usage: scripts/adr-new.sh \"<変更を一文で>\"" >&2
  exit 2
fi
if [ ! -f "$template" ]; then
  echo "adr-new: $template がありません" >&2
  exit 2
fi

mkdir -p "$dir"

last=$(ls "$dir" 2>/dev/null | sed -n 's/^\([0-9][0-9][0-9][0-9]\)-.*/\1/p' | sort -n | tail -1)
next=$(printf '%04d' $((10#${last:-0} + 1)))

# ファイル名用のslug: 空白を-に、パス記号・句読点を落とす。日本語はそのまま残す。
slug=$(printf '%s' "$title" \
  | tr '[:upper:]' '[:lower:]' \
  | sed -e 's/[[:space:]]\{1,\}/-/g' \
        -e 's/[\/\\:*?"<>|]/ /g' \
        -e 's/[、。，．・（）()「」『』【】\[\]{}]/ /g' \
        -e 's/[,.!?;:&\x27"`]/ /g' \
        -e 's/[[:space:]]\{1,\}/-/g' \
        -e 's/-\{1,\}/-/g' \
        -e 's/^-//' -e 's/-$//' \
  | cut -c1-60)
[ -n "$slug" ] || slug="decision"

file="$dir/$next-$slug.md"
today=$(date +%Y-%m-%d)

files=$(git -c core.quotepath=false diff --cached --name-status 2>/dev/null || true)
[ -z "$files" ] && files=$(git -c core.quotepath=false diff --name-status 2>/dev/null || true)

rows=$(mktemp)
if [ -n "$files" ]; then
  printf '%s\n' "$files" | while IFS=$'\t' read -r st f1 f2; do
    case "$st" in
      A*) label=追加 ;;
      D*) label=削除 ;;
      R*) label=移動 ;;
      *)  label=変更 ;;
    esac
    path=$f1
    [ -n "${f2:-}" ] && path="$f1 → $f2"
    printf '| `%s` | %s | <!-- TODO: なぜ触ったか --> |\n' "$path" "$label"
  done > "$rows"
else
  printf '| <!-- TODO: パス --> | 追加 | <!-- TODO: なぜ触ったか --> |\n' > "$rows"
fi

awk -v num="$next" -v title="$title" -v date="$today" -v rowsfile="$rows" '
  /^# ADR NNNN:/ { print "# ADR " num ": " title; next }
  /^\- 日付: YYYY-MM-DD/ { print "- 日付: " date; next }
  /<!-- TODO: パス -->/ {
    while ((getline line < rowsfile) > 0) print line
    close(rowsfile)
    next
  }
  { print }
' "$template" > "$file"

rm -f "$rows"
echo "$file"
