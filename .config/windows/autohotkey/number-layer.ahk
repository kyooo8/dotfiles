#Include ".\keymap-input.ahk"

; 数字は参照元と同じ通常の数字キー。NumLock OFF でも数字を入力する。
; [ → Backspace は Mouse 以外で共通の keymaps.ahk 側が処理する。
NumberKeys() {
    return Map(
        "e", "End",
        "u", "7",
        "i", "8",
        "o", "9",
        "a", "Home",
        "d", "Delete",
        "f", "Right",
        "b", "Left",
        "p", "Up",
        "n", "Down",
        "h", "Backspace",
        "j", "4",
        "k", "5",
        "l", "6",
        ";", "0",
        "m", "1",
        ",", "2",
        ".", "3",
        "/", "NumLock"
    )
}

SendNumberKey(key, *) {
    ; Shift 選択、Ctrl+矢印など、押されている修飾キーを維持する。
    Send("{Blind}{" key "}")
}

RegisterNumberLayer(predicate) {
    HotIf(predicate)
    for key, target in NumberKeys()
        Hotkey("*" key, RunMappedKey.Bind(key, SendNumberKey.Bind(target)), "On")
    HotIf()
}
