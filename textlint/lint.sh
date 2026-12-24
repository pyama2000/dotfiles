#!/bin/sh
set -u

script_dir=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)
bin="$script_dir/node_modules/.bin/textlint"

if [ "$#" -eq 0 ]; then
  echo '検査するMarkdownファイルを指定してください。' >&2
  exit 2
fi
if [ ! -x "$bin" ]; then
  echo "textlintの依存がありません。npm ci --prefix \"$script_dir\"を実行してください。" >&2
  exit 2
fi
# textlintは--rulesdirに残ったルールだけで動くので、欠けたルールは先に確かめる。
for rule in contextual-words.js japanese-markdown.js no-doubled-joshi.js lib/is-for-agents.js; do
  if [ ! -r "$script_dir/rules/$rule" ]; then
    echo "textlintの自作ルールを読めません: $script_dir/rules/$rule" >&2
    exit 2
  fi
done
for file do
  if [ ! -f "$file" ]; then
    echo "検査するファイルがありません: $file" >&2
    exit 2
  fi
  case "$file" in
    *.md) ;;
    *)
      echo "Markdownファイルではありません (.md): $file" >&2
      exit 2
      ;;
  esac
done

output_file=$(mktemp "${TMPDIR:-/tmp}/textlint-output.XXXXXX") || {
  echo 'textlintの出力用一時ファイルを作れませんでした。' >&2
  exit 2
}
trap 'rm -f "$output_file"' EXIT HUP INT TERM

# textlintは設定、辞書、ルールを読めないときも終了コード1を返すので、出力の中身で指摘と区別する。
run() {
  if "$bin" "$@" > "$output_file"; then
    return 0
  else
    code=$?
  fi
  if [ "$code" -eq 1 ] && { [ ! -s "$output_file" ] || grep -Fq 'No rules found' "$output_file"; }; then
    echo 'textlintの設定を読み込めませんでした。' >&2
    exit 2
  fi
  cat "$output_file"
  if [ "$code" -gt 1 ]; then
    echo "textlintの実行に失敗しました (終了コード$code)。" >&2
    exit 2
  fi
  return 1
}

status=0
run --config "$script_dir/.textlintrc.json" "$@" || status=1
# 自作のルールは別に実行する。--rulesdirを上の実行に加えると、設定が壊れていても「No rules found」が出なくなる。
run --no-textlintrc --rulesdir "$script_dir/rules" "$@" || status=1
exit "$status"
