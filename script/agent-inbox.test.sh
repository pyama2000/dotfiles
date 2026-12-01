#!/usr/bin/env bash
# agent-inbox の記録と削除の自己点検。実行: bash script/agent-inbox.test.sh
set -eu
cd "$(dirname "$0")"
AGENT_INBOX_DIR="$(mktemp -d)"
export AGENT_INBOX_DIR
trap 'rm -rf "$AGENT_INBOX_DIR"' EXIT
unset AGENT_INBOX FZF_PROMPT HERDR_PANE_ID

stop() { jq -n --arg m "$1" '{last_assistant_message: $m, session_id: "s1", cwd: "/tmp"}' | ./agent-inbox record; }
n() { find "$AGENT_INBOX_DIR/$1" -type f 2>/dev/null | wc -l | tr -d ' '; }
titles() { jq -r .title "$AGENT_INBOX_DIR"/main/*.json | sort | paste -sd, -; }
eq() { [ "$2" = "$3" ] || { echo "NG: $1: 期待「$3」 実際「$2」"; exit 1; }; }

# 見出し2つの発言は2件になり、前置きは別の欄へ入る
stop $'了解しました。\n\n## 報告: W-B Issueの下書き\n投稿してよいですか。\n\n## 報告：W-A スナップショット\n進めてよいですか。'
eq "見出し2つ" "$(n main)" 2
eq "作業名" "$(titles)" "W-A スナップショット,W-B Issueの下書き"
eq "前置き" "$(n other)" 1

# Bを消してもAは残る
b=$(grep -l 'W-B' "$AGENT_INBOX_DIR"/main/*.json)
./agent-inbox remove "$b"
eq "Bを消す" "$(titles)" "W-A スナップショット"
eq "本文" "$(jq -r .body "$AGENT_INBOX_DIR"/main/*.json)" "進めてよいですか。"

# 見出しの無い発言は別の欄へ、作業名の無い見出しは主な一覧へ
stop "Aは本番で進めてよいですか"
eq "見出しなし" "$(n main),$(n other)" "1,2"
stop "## 報告:"
eq "名前なし" "$(titles)" "(名前なし),W-A スナップショット"

# コードブロックの中の見出しと、行頭でない見出しは報告にしない
stop $'書き方の例です。\n```\n## 報告: 例\n```\n文中の ## 報告: も対象外です。'
eq "コードブロック" "$(n main),$(n other)" "2,3"

# 除外の印があれば何も残さない。空の発言も残さない
AGENT_INBOX=off stop "## 報告: ワーカーの完了"
stop ""
eq "除外と空" "$(n main),$(n other)" "2,3"

# 印を付けたペインは残さず、印を外すと残る
HERDR_PANE_ID=w9:p9 ./agent-inbox off
HERDR_PANE_ID=w9:p9 stop "## 報告: 委任先の完了"
eq "ペインの印" "$(n main),$(n other)" "2,3"
./agent-inbox on w9:p9
HERDR_PANE_ID=w9:p9 stop "## 報告: 印を外した後"
eq "印を外す" "$(n main),$(n other)" "3,3"

# 保存先の外のファイルは消さない
touch "$AGENT_INBOX_DIR/../agent-inbox-outside.json"
./agent-inbox remove "$AGENT_INBOX_DIR/../agent-inbox-outside.json"
[ -e "$AGENT_INBOX_DIR/../agent-inbox-outside.json" ] || { echo "NG: 保存先の外を消した"; exit 1; }
rm -f "$AGENT_INBOX_DIR/../agent-inbox-outside.json"

# 続けて押したCtrl-Xが消し終えた報告を指したら、見えている一覧で次に残る報告を消す。末尾なら上の報告を消す
m="$AGENT_INBOX_DIR/main"
rm -f "$m"/*.json
for i in 1 2 3 4; do echo '{}' >"$m/$i.json"; done
left() { find "$m" -type f -exec basename {} \; | sort | paste -sd, -; }
printf '%s\tx\n' "$m/1.json" "$m/2.json" "$m/3.json" "$m/4.json" >"$AGENT_INBOX_DIR/shown"
./agent-inbox remove "$m/1.json" "$AGENT_INBOX_DIR/shown"
./agent-inbox remove "$m/1.json" "$AGENT_INBOX_DIR/shown"
eq "続けて消す" "$(left)" "3.json,4.json"
./agent-inbox remove "$m/4.json" "$AGENT_INBOX_DIR/shown"
./agent-inbox remove "$m/4.json" "$AGENT_INBOX_DIR/shown"
eq "末尾から続けて消す" "$(left)" ""

# 一覧の欄は、fzfのプロンプトで見分ける
case "$(FZF_PROMPT='念のため見る> ' ./agent-inbox toggle)" in *"list main"*) ;; *) echo "NG: 欄の切り替え"; exit 1 ;; esac
case "$(FZF_PROMPT='読んで対応する> ' ./agent-inbox toggle)" in *"list other"*) ;; *) echo "NG: 欄の切り替え"; exit 1 ;; esac

echo "OK"
