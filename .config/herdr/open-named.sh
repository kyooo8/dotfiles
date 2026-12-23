#!/bin/sh
# Herdr のポップアップから、用途を入力してからタブ・ペインを作成する。
herdr_bin=${HERDR_BIN_PATH:-herdr}

fail() {
    printf '\n%s\nEnter で閉じる: ' "$*" >&2
    IFS= read -r ignored
    exit 1
}

case "$1" in
    tab)
        [ -n "${HERDR_ACTIVE_WORKSPACE_ID:-}" ] || fail 'アクティブなワークスペースがありません。'
        prompt='新しいタブの用途'
        ;;
    right|down)
        [ -n "${HERDR_ACTIVE_PANE_ID:-}" ] || fail '分割するペインがありません。'
        command -v jq >/dev/null 2>&1 || fail 'ペインの作成には jq が必要です。'
        prompt='新しいペインの用途'
        ;;
    *) exit 2 ;;
esac

printf '取消: Ctrl+D（入力が空のとき）\n\n'
while :; do
    printf '%s: ' "$prompt"
    IFS= read -r name || exit 0
    case "$name" in
        *[![:space:]]*) break ;;
    esac
    printf '空欄では作成できません。\n'
done

if [ "$1" = tab ]; then
    "$herdr_bin" tab create --workspace "$HERDR_ACTIVE_WORKSPACE_ID" --label "$name" --focus >/dev/null \
        || fail 'タブを作成できませんでした。'
else
    result=$("$herdr_bin" pane split --pane "$HERDR_ACTIVE_PANE_ID" --direction "$1" --focus) \
        || fail 'ペインを分割できませんでした。'
    pane_id=$(printf '%s\n' "$result" | jq -er '.result.pane.pane_id | strings | select(length > 0)') \
        || fail '作成したペインの ID を取得できませんでした。'
    # 末尾の空白は Herdr 側で除去される。CLI が名前「--clear」をオプション扱いするのを防ぐ。
    if ! "$herdr_bin" pane rename "$pane_id" "$name " >/dev/null; then
        "$herdr_bin" pane close "$pane_id" >/dev/null || fail "名前を付けられなかったペイン ($pane_id) を閉じられませんでした。"
        fail '名前を付けられなかったため、作成したペインを閉じました。'
    fi
fi
