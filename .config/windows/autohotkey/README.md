# Windows キーマップ

AutoHotkey **v2**、US 配列向け。Karabiner の `assets/complex_modifications` と
`homemade-keyboard/keymap.yaml` の Number・Symbol・Mouse を移植したもの。配列は `keymap.yaml` を正とする。

## 起動

- `custom.ahk`: 全レイヤー + 既存の Alt → Ctrl ショートカット（WezTerm の例外込み）。通常はこちら。
- `noKeybord.ahk`: 全レイヤーのみ。ファイル名は既存の起動設定との互換性のため維持。
- `only-symbol-layer.ahk`: F24 を送るファームウェア向けの Symbol 単体版。配列は新しいものに更新。
- `alt.ahk`: 既存の Alt ショートカットだけを使う場合の単体入口。

これらを重複起動しないこと。`#SingleInstance` は別名のスクリプト間の競合を防がない。
古いスクリプトをトレイから終了してから、必要な入口を起動する。
全レイヤー版の Symbol は F24 から `/` に変更。F24 は Symbol 単体版だけで使用する。
`keymap.ahk` は同じ配列を1ファイルで実装した簡易版（単独押しの閾値 1000ms）。これも他の入口と重複起動しない。

## 外付けキーボード接続中は無効

`external-keyboard.ahk` に登録した外付けキーボード（VIA で配列を持つもの）が接続されている間は、
右 Alt / `;` / `/` / 右 Shift のレイヤーと `[` → Backspace、`'` → Enter を止める。F18 → 左 Ctrl と `alt.ahk` のショートカットは残す。
AHK は入力元のキーボードを区別できないため、キー入力ごとではなく接続の有無で切り替える。
接続中は内蔵キーボードでもレイヤーが効かない。

- 判定は `Win32_PnPEntity` のキーボード一覧に、`ExternalKeyboardIds()` の文字列を含む DeviceID があるかどうか。
- 起動時と `WM_DEVICECHANGE` の約1秒後に判定し、状態が変わったらツールチップで通知する。
- Bluetooth LE は切断すると HID ノードが消えるので、切断で元に戻る。ドングルは挿している間ずっと接続扱い。
- `keymap.ahk`（簡易版）には未対応。

キーボードを追加するときは、PowerShell で接続前後の一覧を比べて、増えた DeviceID の一部を登録する。

```powershell
Get-PnpDevice -Class Keyboard -PresentOnly | Select-Object InstanceId
```

## 切り替え

| キー | 単独で押して離す | 押しながら操作 |
| --- | --- | --- |
| F18（Change Key で CapsLock の位置に割り当て） | 左 Ctrl（F18 は送らない） | 左 Ctrl |
| 右 Alt | 何も送らない | Number |
| `;` | `;`（Shift 併用は `:`） | Symbol |
| `/` | `/`（Shift 併用は `?`） | Symbol |
| 右 Shift | Esc | Mouse |

右 Alt は Number 専用で、通常の右 Alt としては使えない。以前の Hyper（`;` 長押し）と Hyper+Space の IME 切り替えは
`keymap.yaml` にないため削除した。IME の切り替えは Windows / IME 側のキー設定を使う。

レイヤーは押した直後から有効。単独押しは 200ms 未満で、押している途中に
他のキー・マウスボタン・ホイールを操作していない場合のみ送る。
長押しの解放で文字が出ないよう、[Karabiner の既定値（1000ms）](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to-if-alone/)
から短くしている。閾値は `layer-state.ahk` の `TapTimeoutMs`。
キーの自動リピートで判定時間を延長しない。
ホットキーで抑制される入力は `RunMappedKey` で単独押しを取り消し、
通常入力だけを InputHook で補足する。

Number・Symbol・Mouse は同時に有効にならず、先に押したレイヤーが優先される。
例えば Number 中の `/` は NumLock、Number 中の `;` は 0、Mouse 中の `;` は右移動になる。
未割り当てキーは通常入力を通す。Mouse 以外では `[` → Backspace、`'` → Enter。
以前の `/` → Backspace は新しい切り替え操作に置き換わる。

## 配列

Number:

| キー | 出力 |
| --- | --- |
| F / B / P / N | → / ← / ↑ / ↓ |
| A / E | Home / End |
| D / H | Delete / Backspace |
| U / I / O | 7 / 8 / 9 |
| J / K / L | 4 / 5 / 6 |
| M / `,` / `.` | 1 / 2 / 3 |
| `;` | 0 |
| `/` | NumLock |
| `[` | Backspace（Base と同じ） |

数字は参照先と同じ通常の数字キーなので NumLock OFF でも数字になる。
Shift や Ctrl は維持する（Shift+矢印で選択、Shift+数字は通常の記号入力）。

Symbol（IME OFF 時）:

```text
キー   Q W E   T   U I   P
出力   ' ! =   ~   _ |   %
キー   A S D F G H J K L
出力   @ # $ ( { } ) & \
キー   Z X C V B N M ,
出力   ` * ^ " [ ] - +
```

IME ON 時は既存と同じ全角相当（例: `（`、`［`、`’`、`”`）を送る。

Mouse:

| キー | 操作 |
| --- | --- |
| O / K / L / `;` | マウス移動 ↑ / ← / ↓ / → |
| F | 移動速度 2 倍 |
| I / P / `/` | 左 / 右 / 中ボタン（押している間保持、ドラッグ可能） |
| `[` / `'` | 戻る / 進むボタン |
| U / J | 下 / 上スクロール |
| `,` / `.` | 左 / 右スクロール |
| A / Z / M | 音量増 / 音量減 / ミュート |
| D / C | 輝度 +10 / -10 ポイント |

移動とスクロールは OS のキーリピート待ちなしで継続する。
Mouse を先に離した場合とスクリプト終了時にも、送信したマウスボタンを解放する。
輝度変更は Windows の [WmiSetBrightness](https://learn.microsoft.com/en-us/windows/win32/wmicoreprov/wmisetbrightness-method-in-class-wmimonitorbrightnessmethods)
対応パネルだけが対象。非対応の場合は短い通知を出す。外部モニターの DDC/CI 制御は実装していない。

## 移植上の差分

- Karabiner にある機種別除外は未移植。通常の AHK ホットキーなので全キーボードに適用される。
- Mouse の追加ボタンは Karabiner の `[` / `'` を採用。40% キーボード用 YAML では対応する位置が BS / Enter になっている。
- macOS の Command / Option は Windows の Win / Alt に対応。マウス速度・スクロール量・輝度刻みは Windows 用の値。
- Symbol の IME 別全角入力は参照先への厳密な一致より、既存 AHK の動作維持を優先。

- Number のトリガー（右 Alt）と 0 の位置（`;`）、`;` 長押しの Symbol は `keymap.yaml` に従う。参照時点の Karabiner は `;` 長押し = Number、0 は Y のまま。
- Symbol の配列（括弧類を左手ホーム段へ移動）は `keymap.yaml` に従う。参照時点の Karabiner は旧配列のまま。
- CapsLock 位置は `keymap.yaml` に従い左 Ctrl のみ。参照時点の Karabiner は F18 長押し = Hyper のまま。

`homemade-keyboard/README.md` は分割用ファイルを案内しているが、参照時点ではそのファイルがなく、代わりに laptop 用ファイルがある。
同 README のレイヤー一覧は Base / Number / Symbol だが、実際の `keymap.yaml` には Mouse もある。
配列は README ではなく YAML と Karabiner のルールに従った。

## 検証

配列宣言の照合（Python 標準ライブラリのみ）:

```sh
python3 tests/check_reference.py /path/to/karabiner/assets/complex_modifications
```

Number・Symbol・Mouse のキーと出力を参照 JSON と全件照合する（`keymap.ahk` は対象外）。
併せて Include 先の存在と、クラス名を大文字小文字違いの変数で上書きしていないかを検査する。
AHK の構文、ホットキーの発火、IME、機器操作を検証するものではない。

Windows での状態遷移テスト（AutoHotkey v2 の実行ファイルで実行）:

```powershell
AutoHotkey64.exe /ErrorStdOut /Validate custom.ahk
AutoHotkey64.exe /ErrorStdOut /Validate noKeybord.ahk
AutoHotkey64.exe /ErrorStdOut /Validate only-symbol-layer.ahk
AutoHotkey64.exe /ErrorStdOut /Validate keymap.ahk
AutoHotkey64.exe /ErrorStdOut tests\layer-state.test.ahk
AutoHotkey64.exe /ErrorStdOut tests\external-keyboard.test.ahk
```

[`/Validate`](https://www.autohotkey.com/docs/v2/Scripts.htm#validate) は読み込み時の構文を検査し、入力の変更を開始せずに終了する。
最後の状態遷移テストは単独押し・同時押し・リピート・長押し・レイヤー競合・解放後の復帰を検証する。
実際のキーイベント経路は次の実機確認が必要。

| 確認 | 期待結果 |
| --- | --- |
| `;` / `/` の短押し、Shift 併用、Shift を先に離す | `;` / `/` が一度だけ送られる。Shift 併用は `:` / `?` |
| `[` / `'` を Base と Mouse で押す | Base は Backspace / Enter、Mouse は戻る / 進む。修飾キーを維持 |
| 右 Alt+F/B/P/N/A/E/D/H、Shift+右 Alt+F | 右/左/上/下/Home/End/Delete/Backspace、右方向の選択 |
| 右 Alt+`;`/`[`/`/`/右 Shift | 0 / Backspace / NumLock / 右 Shift。Symbol・Mouse にならない |
| 右 Alt 単独 | 何も入力されず、メニューバーも開かない |
| `;`+G / F / B | `{` / `(` / `[`。解放時に `;` が出ない |
| F18+C/V、F18 短押し | Ctrl+C/V、何も入力されない。解放後に Ctrl が残らない |
| `/`+G / F / B を IME ON/OFF で実行 | `{` / `(` / `[` と各全角相当。余分な `/` が出ない |
| `/`+右 Shift | 右 Shift。Mouse にならない |
| レイヤー中に未割り当てキー・マウスを操作 | その操作が通り、解放時の単独文字は出ない |
| 右 Shift+I を保持して O/K/L/`;`、I または右 Shift を先に離す | ドラッグと停止。クリックが押しっぱなしにならない |
| Mouse 中に F、各ホイール・追加ボタン・音量・輝度 | 表の操作。非対応輝度では通知 |
| `;` / `/` を200ms以上保持して離す | 単独でも `;` / `/` を送らない |
| `;`+`'`、`/`+Q、`/`+F18 を200ms未満で押して離す | Enter / 記号 / Ctrl のみ。解放時に `;` / `/` を追加しない |
| Number/Symbol/Mouse のトリガーを異なる順序で押す | 先のレイヤーを保持し、解放後は通常入力に戻る |
| 外付けキーボードの接続・切断（Bluetooth の切断、ドングルの抜き差し） | ツールチップ表示。接続中は外付けの `[` / `'` がそのまま入力され、切断後は内蔵の `;` / `/` レイヤーが戻る |
| custom の Alt+C/V、WezTerm 内の Alt+C/V | 既存ショートカットが維持され、レイヤー中は配列が優先される |

WSL からは `/mnt/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe` に `wslpath -w` で変換したパスを渡して実行できる。
