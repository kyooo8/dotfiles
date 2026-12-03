#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ".\layer-state.ahk"
#Include ".\symbol-layer.ahk"
#Include ".\number-layer.ahk"
#Include ".\mouse-layer.ahk"
#Include ".\external-keyboard.ahk"

global layerState := HoldLayerState()
global layerTap := ""

; 未割り当てキーの監視用。抑制するホットキーは RunMappedKey で別途通知する。
; 常時監視するのはキーイベントのみ。入力文字列は収集しない。
; 自分で送った記号を単独押し判定に混ぜない。
global keyObserver := InputHook("V L0 I101")
keyObserver.KeyOpt("{All}", "N")
keyObserver.OnKeyDown := ObservePhysicalKey
keyObserver.Start()

RegisterSymbolLayer(HoldLayerActive.Bind("symbol"))
RegisterNumberLayer(HoldLayerActive.Bind("number"))
RegisterMouseLayer(HoldLayerActive.Bind("mouse"))
RegisterHoldKey("RAlt", "number")
RegisterHoldKey(";", "symbol")
RegisterHoldKey("/", "symbol")
RegisterHoldKey("RShift", "mouse")
OnExit(ReleaseHeldInputs)
StartExternalKeyboardWatch()

HoldLayerActive(name, *) {
    global layerState
    return layerState.Active = name
}

HoldCanStart(key, *) {
    global layerState, externalKeyboard
    ; 外付けキーボード接続中は新しく始めない。保持中のレイヤーは最後まで扱う。
    return layerState.Trigger = key || (!externalKeyboard && layerState.Active = "")
}

HoldOwnsKey(key, *) {
    global layerState
    return layerState.Active != "" && layerState.Trigger = key
}

RegisterHoldKey(key, layer) {
    HotIf(HoldCanStart.Bind(key))
    Hotkey("*" key, StartHoldLayer.Bind(key, layer), "On")
    HotIf(HoldOwnsKey.Bind(key))
    Hotkey("*" key " up", EndHoldLayer.Bind(key), "On")
    HotIf()
}

TapSequence(key) {
    ; 修飾キーを先に離しても、短押し開始時の組み合わせを保つ。
    modifiers := ""
    for name, prefix in Map("Ctrl", "^", "Alt", "!", "Shift", "+", "LWin", "#", "RWin", "#")
        if GetKeyState(name)
            modifiers .= prefix
    return modifiers "{" key "}"
}

StartHoldLayer(key, layer, *) {
    global layerState, layerTap
    if !layerState.Press(layer, key, A_TickCount)
        return
    ; 短押しは元のキー（Mouse は Esc、Number は何も送らない）、保持中はレイヤー。レイヤー利用後は送らない。
    layerTap := layer = "number" ? "" : TapSequence(layer = "mouse" ? "Esc" : key)
    if layer = "mouse"
        SetTimer(MouseLayerTick, 16)
}

EndHoldLayer(key, *) {
    global layerState, layerTap
    wasMouse := layerState.Active = "mouse"
    tap := layerState.Release(key, A_TickCount)
    if wasMouse
        StopMouseLayer()
    if tap && layerTap != ""
        Send(layerTap)
}

ObservePhysicalKey(ih, vk, sc) {
    global layerState
    if layerState.Active != "" && sc != GetKeySC(layerState.Trigger)
        layerState.Observe("other key")
}

ObserveMouse(*) {
    global layerState
    layerState.Observe("mouse")
}

ReleaseF18Ctrl(*) {
    if !GetKeyState("LCtrl", "P")
        Send("{Blind}{LCtrl up}")
}

ReleaseHeldInputs(*) {
    StopMouseLayer()
    if GetKeyState("F18", "P")
        ReleaseF18Ctrl()
}

; [ → Backspace、' → Enter。Mouse ではそれぞれ戻る・進むボタン。
; 外付けキーボードは自前の BS / Enter を持つので変換しない。
#HotIf !externalKeyboard && !HoldLayerActive("mouse")
*[::RunMappedKey("[", Send.Bind("{Blind}{Backspace}"))
*'::RunMappedKey("'", Send.Bind("{Blind}{Enter}"))
#HotIf

; F18（CapsLock の位置）は左 Ctrl。単独押しでも F18 は送らない。
; RunMappedKey を通し、レイヤーの単独押しを取り消す。
*F18::RunMappedKey("F18", Send.Bind("{Blind}{LCtrl downR}"))
*F18 up::ReleaseF18Ctrl()

; Karabiner の to_if_alone と同様、マウス操作も単独押しを取り消す。
~*LButton::ObserveMouse()
~*RButton::ObserveMouse()
~*MButton::ObserveMouse()
~*XButton1::ObserveMouse()
~*XButton2::ObserveMouse()
~*WheelUp::ObserveMouse()
~*WheelDown::ObserveMouse()
~*WheelLeft::ObserveMouse()
~*WheelRight::ObserveMouse()
