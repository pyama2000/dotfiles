#!/bin/sh
set -eu

script_dir=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)
tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/textlint-test.XXXXXX")
# TMPDIRの末尾の「/」で「//」が入ると、textlintが出力するパスと一致しない
tmpdir=$(CDPATH='' cd "$tmpdir" && pwd)
trap 'rm -rf "$tmpdir"' EXIT HUP INT TERM
failed=0

# チームの共有ディレクトリの中では形の検査が外れるので、外側のつもりで作るファイルを試せない
case "$tmpdir/" in
  */team/* | */.team/* | *-team/*)
    echo "一時ディレクトリのパスにチームの共有ディレクトリ (team、.team、*-team) が入っています。TMPDIRを別の場所にしてください: $tmpdir" >&2
    exit 2
    ;;
esac

fail() {
  printf '失敗: %s\n' "$*" >&2
  failed=1
}

check() {
  expected=$1
  shift
  if "$@" > "$tmpdir/stdout" 2> "$tmpdir/stderr"; then
    actual=0
  else
    actual=$?
  fi
  if [ "$actual" -ne "$expected" ]; then
    fail "終了コード${expected}を期待しましたが${actual}でした: $*"
    cat "$tmpdir/stderr" >&2
  fi
}

# ファイルごとに、語・形・助詞の指摘の有無を規則の名前で確かめる
check_findings() {
  expected=$1
  shift
  "$script_dir/lint.sh" "$@" > "$tmpdir/stdout" 2> "$tmpdir/stderr" || true
  for file do
    actual=$(awk -v file="$file" '
      /^\// { current = $0 }
      current == file && /(contextual-words|prh)$/ { word = 1 }
      current == file && /japanese-markdown$/ { shape = 1 }
      current == file && /doubled-joshi$/ { joshi = 1 }
      END { print (word ? "語" : "") (shape ? "形" : "") (joshi ? "助詞" : "") }' "$tmpdir/stdout")
    [ "$actual" = "$expected" ] || fail "「$expected」の指摘を期待しましたが「$actual」でした: ${file#"$tmpdir"/}"
  done
}

# 空行で区切った文が1つ残らず指摘されることを確かめる
check_every_line() {
  "$script_dir/lint.sh" "$1" > "$tmpdir/stdout" 2> "$tmpdir/stderr" || true
  sed -nE 's/^ +([0-9]+):[0-9]+ .*/\1/p' "$tmpdir/stdout" | sort -u > "$tmpdir/lines"
  missed=$(awk -v lines="$tmpdir/lines" 'BEGIN { while ((getline line < lines) > 0) hit[line] = 1 } NF && !(FNR in hit)' "$1")
  [ -z "$missed" ] || fail "指摘されない文があります:
$missed"
}

printf '今日は晴れです。\n' > "$tmpdir/clean.md"
printf '土台を作ります。\n' > "$tmpdir/word.md"
printf '土台を作ります。\n' > "$tmpdir/word.json"
printf '検査と突き合わせて既定では疑われる状態も崩さない。\n' > "$tmpdir/allowed.md"
printf '今日は晴れて、風が吹き、外へ出ます。\n' > "$tmpdir/commas.md"
printf '%s\n' '- **見出し**：説明' > "$tmpdir/list.md"
printf '反映漏れがある。\n' > "$tmpdir/leak-noun.md"
printf '設定が静かに漏れる。\n' > "$tmpdir/leak-verb.md"

check 0 "$script_dir/lint.sh" "$tmpdir/clean.md"
check 1 "$script_dir/lint.sh" "$tmpdir/word.md"
check 0 "$script_dir/lint.sh" "$tmpdir/allowed.md"
check 1 "$script_dir/lint.sh" "$tmpdir/commas.md"
check 0 "$script_dir/lint.sh" "$tmpdir/list.md"
check 0 "$script_dir/lint.sh" "$tmpdir/leak-noun.md"
check 1 "$script_dir/lint.sh" "$tmpdir/leak-verb.md"
check 2 "$script_dir/lint.sh"
check 2 "$script_dir/lint.sh" "$tmpdir/missing.md"
check 2 "$script_dir/lint.sh" "$tmpdir/word.json"

# 利用者のレビューで決まった語: 終止形と活用
sed G > "$tmpdir/user-words.md" <<'EOF'
サーバーは200の応答を返します。
CDNは保存した応答を返します。
JA4はTLSの指紋です。
アクセスログで406の行を調べます。
NGWAFがリクエストを遮断する。
鍵を足す。
VCLに条件を足しました。
記録と照らす。
記録と照らし合わせて調べる。
失敗したら試し直します。
許可元を絞った。
設定が書き写される。
条件に当たったリクエストです。
キャッシュで答えられないリクエストです。
`is_blocked` が真なら406を返します。
キーは人が手元のCLIで発行します。
初回だけ人が `account_id` を書き換えます。
ARNは人が入れます。
実際の値は人があとで入れる。
アプリのサーバーを6台に増やします。
Lambda関数でこの画面のアプリを動かします。
アプリのコードは別のリポジトリにあります。
別名は `app.example.com` で、利用者のリクエストを受け取ります。
鍵の別名をAWS KMSに登録します。
ブラウザはログインの状態を一時的に覚えます。
最小権限のポリシーを組みます。
検索用のクエリを組んで実行します。
デプロイするとアプリが再起動します。
EOF
check_every_line "$tmpdir/user-words.md"

# 同じ語でも意味が違う文は指摘しない
sed G > "$tmpdir/other-meanings.md" <<'EOF'
監視対象をICMPエコー応答で確認します。
認証装置に指紋を登録します。
商品コードが406の行を削除します。
ネットワークを遮断します。
設定値に1を足します。
合計は成功数と失敗数を足して求めます。
規則に照らして判断します。
条件を絞り込みます。
これが真の原因です。
本人が値を設定します。
3人が値を更新します。
使う人が値を入れます。
人が読む文書を作成します。
承認するかは人が判断します。
ファイルを別名で保存します。
CNAMEレコードはDNSの別名を定義します。
認証局が識別名をLambdaに渡します。
チームを組んで対応します。
条件を組み合わせます。
改善に取り組みます。
Slackアプリを追加します。
スマホのアプリをストアから入れます。
アプリ内課金をAPIで確認します。
英単語を一時的に覚えても定着しません。
人が受け入れられる待ち時間は短いです。
人が実行する変更と比べます。
人が入力した文章を保存します。
人が取り消した場合は返金します。
GraphQLのaliasは、フィールドに付ける別名です。
地図アプリの事業者がAPIを呼びます。
外部のアプリ開発者にAPIを公開します。
配送員向けアプリのサーバーをGoで書きます。
この広さなら人が入れます。
承認の記録は、AIではなく人が作成します。
申請者の別名は `blue` です。
利用者はブラウザに表示された数字を一時的に覚えます。
親族だけで結婚式を組む。
タップするとアプリを起動します。
アイコンからアプリを再起動します。
人が料理を作ります。
この店の値札は人が作ります。
このファイルの別名は `config.json` です。
AWSはAmazon Web Servicesの別名です。
ブラウザが表示した番号を一時的に覚えてください。
タブレットでアプリを再起動します。
サーバーに接続できないときは、パソコンのアプリを再起動してください。
パソコンからアプリのログをサーバーに送信します。
認証アプリのコードを入力します。
不具合が続くときは、アプリのログを送ってください。
EOF
check 0 "$script_dir/lint.sh" "$tmpdir/other-meanings.md"

# 同じ助詞の繰り返し。「を」「が」「は」は一文のどこでも、ほかの助詞は隣り合うときだけ指摘する
sed G > "$tmpdir/doubled-joshi.md" <<'EOF'
利用者の端末の設定を確認します。
タイムアウトを3秒に延ばし、リトライ回数を2回に減らします。
同じ週に証明書が失効し、外部連携で認証エラーが続きました。
申請は当日に承認され、差し戻しは翌日に届きます。
条件に一致するリクエストに番号を付けます。
Lambda側でTerraformで管理します。
原因は設定と権限と回線です。
EOF
check_every_line "$tmpdir/doubled-joshi.md"
# 並列や定型の形と、離れた「を」「が」「は」以外の助詞は指摘しない
sed G > "$tmpdir/good-joshi.md" <<'EOF'
設定が正しいかどうかを確認します。
原因も現状も分かりません。
コードにもREADMEにも説明がありません。
手動でも自動でも起動します。
ファイルを消したり移したりしません。
権限を調べていて、原因はまだ分かっていません。
対象は本番か検証か分かりません。
サービスの一覧は、次のコマンドで取得します。
開始前に権限を調べて表に書きます。
手順書で決めた値は、起動時に自動で入ります。
設定と一致した行を、一覧と比べます。
駅まで歩き、電車で空港まで行きます。
昨年よりも売上を伸ばし、予想よりも早く終えました。
昨年より売上が増え、予想より利益も出ました。
EOF
check 0 "$script_dir/lint.sh" "$tmpdir/good-joshi.md"

# リンクと箇条書きの形
sed G > "$tmpdir/shapes.md" <<'EOF'
ログはAPI[リファレンス](a.md) の説明です。
ログは [リファレンス](a.md)の説明です。
処理をやめました ([PR](a.md))。
- 設定を変更する。
- 設定を変更する。管理者が承認する
EOF
check_every_line "$tmpdir/shapes.md"
sed G > "$tmpdir/good-shapes.md" <<'EOF'
詳細は [リンク](a.md) です。
[リンク](a.md)、次の文です。
[HTTP](a.md)/2 の列です。
- 利用者が変更し、管理者に承認を頼む
EOF
printf '  変更すると再起動します。反映まで待ちます。\n' >> "$tmpdir/good-shapes.md"
check 0 "$script_dir/lint.sh" "$tmpdir/good-shapes.md"

# エージェントが読む文書では、形と助詞を指摘せずに語だけを指摘する
sample() {
  for file do
    mkdir -p "$tmpdir/$(dirname "$file")"
    printf '%s\n\n' '- 失敗したら[処理](a.md)を再試行する。' '利用者の端末の設定を確認します。' > "$tmpdir/$file"
  done
}
check_samples() {
  expected=$1
  shift
  sample "$@"
  for file do
    shift
    set -- "$@" "$tmpdir/$file"
  done
  check_findings "$expected" "$@"
}
check_samples 語 \
  docs/SKILL.md docs/AGENTS.md docs/CLAUDE.md docs/MEMORY.md \
  plugins/x/skills/y/references/notes.md .claude/projects/x/memory/note.md .claude-work/projects/x/memory/note.md .codex/note.md dotfiles/agents/common.md \
  docs/worker-spec-a.md docs/worker-report.md docs/worker-feedback-1.md docs/worker-plan.md docs/worker-commit.md \
  docs/reviewer-spec-2.md docs/reviewer-brief.md docs/spec-review-1.md docs/codex-review-request.md \
  docs/team-brief.md docs/team-report-a.md docs/to-lead-1.md docs/from-lead-1.md docs/lead-note-1.md
# ほかでも使われる名前は、チームの共有ディレクトリの中だけで外す
for name in approval review-1 stage1-report stage1-plan ja-review-1 ja-report pause-note-a; do
  check_samples 語 "team/$name.md" ".team/$name.md" "x-team/work/$name.md"
  check_samples 語形助詞 "docs/$name.md" "teams/$name.md"
done
check_samples 語形助詞 team/candidates.md .team/candidates.md x-team/candidates.md docs/README.md docs/skills.md my-skills/page.md

# 検査器が設定、辞書、ルールを読めないとき。完全な写しから1つだけ壊す
broken() {
  rm -rf "$tmpdir/broken"
  mkdir "$tmpdir/broken"
  cp -R "$script_dir/lint.sh" "$script_dir/.textlintrc.json" "$script_dir"/prh*.yml "$tmpdir/broken/"
  if [ -d "$script_dir/rules" ]; then cp -R "$script_dir/rules" "$tmpdir/broken/"; fi
  ln -s "$script_dir/node_modules" "$tmpdir/broken/node_modules"
}
broken
check 0 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
printf '{ broken\n' > "$tmpdir/broken/.textlintrc.json"
check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
printf '{"rules":{}}\n' > "$tmpdir/broken/.textlintrc.json"
check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
for dictionary in prh.yml prh-user-review.yml; do
  broken
  rm -f "$tmpdir/broken/$dictionary"
  check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
done
# 本体のnode_modulesには触れず、複製した実体から助詞のルールのパッケージだけを消す
broken
rm "$tmpdir/broken/node_modules"
mkdir "$tmpdir/broken/node_modules"
# 末尾の「/.」が無いと、node_modulesがシンボリックリンクのときにリンクのまま複製され、次のrmが本体に届く
cp -R "$script_dir/node_modules/." "$tmpdir/broken/node_modules/"
check 0 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
package=$(CDPATH='' cd -P "$tmpdir/broken/node_modules/textlint-rule-no-doubled-joshi" && pwd)
case "$package" in
  "$(CDPATH='' cd -P "$tmpdir" && pwd)"/*) rm -rf "$package" ;;
  *) fail "消す場所が一時ディレクトリの外です: $package" ;;
esac
check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
[ -s "$tmpdir/stderr" ] || fail '助詞のルールのパッケージが無いのに、理由が標準エラーに出ません'
for rule in contextual-words.js japanese-markdown.js no-doubled-joshi.js lib/is-for-agents.js; do
  broken
  rm -f "$tmpdir/broken/rules/$rule"
  check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
done
broken
rm -rf "$tmpdir/broken/rules"
check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"
broken
mkdir -p "$tmpdir/broken/rules"
printf 'module.exports = (\n' > "$tmpdir/broken/rules/contextual-words.js"
check 2 "$tmpdir/broken/lint.sh" "$tmpdir/clean.md"

[ "$failed" -eq 0 ] || exit 1
printf 'lint.shの自己検査が通りました。\n'
