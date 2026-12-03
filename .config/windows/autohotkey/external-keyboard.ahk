; ファームウェア（VIA）側で配列を持つ外付けキーボード。接続中は内蔵キーボード用のリマップを止める。
; AHK のキーボードフックは入力元のデバイスを区別できないため、接続の有無で切り替える。
; 値は Win32_PnPEntity の DeviceID に含まれる文字列。
; Bluetooth LE は切断すると HID ノードが消える。ドングルは挿している間ずっと接続扱いになる。
ExternalKeyboardIds() {
    return [
        "VID_36B0&PID_3002",  ; Wireless 2.4G Dongle
        "_CA2F3421D792&"      ; Luma40-1（Bluetooth。ID は BT アドレス）
    ]
}

HasExternalKeyboard(deviceIds) {
    for id in deviceIds
        for pattern in ExternalKeyboardIds()
            if InStr(id, pattern)
                return true
    return false
}

global externalKeyboard := false

UpdateExternalKeyboard() {
    global externalKeyboard
    ids := []
    try {
        for device in ComObjGet("winmgmts:").ExecQuery("SELECT DeviceID FROM Win32_PnPEntity WHERE PNPClass = 'Keyboard'")
            ids.Push(device.DeviceID)
    } catch {
        return  ; 取得できないときは現状維持
    }
    connected := HasExternalKeyboard(ids)
    if connected = externalKeyboard
        return
    externalKeyboard := connected
    ToolTip(connected ? "外付けキーボード接続: 内蔵用リマップ OFF" : "外付けキーボード切断: 内蔵用リマップ ON")
    SetTimer(() => ToolTip(), -2000)
}

ExternalKeyboardChanged(*) {
    ; 接続直後は一覧が揃わないことがあるため、通知が落ち着いてから読む。
    SetTimer(UpdateExternalKeyboard, -1000)
}

StartExternalKeyboardWatch() {
    UpdateExternalKeyboard()
    OnMessage(0x0219, ExternalKeyboardChanged)  ; WM_DEVICECHANGE
}
