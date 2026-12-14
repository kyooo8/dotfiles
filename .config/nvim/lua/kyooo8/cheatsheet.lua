-- 覚えきれない操作のチートシート。<leader>fk で検索できる。
-- 行を足すだけで増やせる: { カテゴリ, キー, 説明（カーソル条件込み）, 例(before → after) }
-- 例の | はカーソル位置。
local entries = {
	-- mini.surround（sa/sd/sr の後に囲み文字。f=関数呼び出し, t=タグ, q=任意の引用符, b=任意の括弧）
	-- sd/sr/sc は「カーソルが囲みの内側（または囲み文字の上）」にあるときだけ効く。外なら sdn/sdl を使う
	{ "surround", "saiw\"", "単語を \"\" で囲む（カーソルは単語のどこでも）", "fo|o → \"|foo\"" },
	{ "surround", "saiw)", "単語を () で囲む（空白なし）", "fo|o → (|foo)" },
	{ "surround", "saiw(", "単語を ( ) で囲む（空白あり）", "fo|o → ( |foo )" },
	{ "surround", "sa$\"", "カーソル位置から行末までを囲む", "a |b c → a \"|b c\"" },
	{ "surround", "saiwf", "単語を関数呼び出しで囲む（関数名を入力）", "fo|o → print(|foo)" },
	{ "surround", "saiwt", "単語をタグで囲む（タグ名を入力）", "fo|o → <b>|foo</b>" },
	{ "surround", "{Visual}sa\"", "選択範囲を囲む", "[foo bar] を選択して sa\" → \"foo bar\"" },
	{ "surround", "sd\"", "周りの \"\" を消す（カーソルは \"\" の内側）", "\"fo|o\" → |foo" },
	{ "surround", "sdf", "関数呼び出しを外す（カーソルは () の内側か関数名）", "print(fo|o) → |foo" },
	{ "surround", "sdt", "周りのタグを消す（カーソルはタグの内側）", "<b>fo|o</b> → |foo" },
	{ "surround", "sr\"'", "\"\" を '' に置き換える（カーソルは \"\" の内側）", "\"fo|o\" → '|foo'" },
	{ "surround", "sr)]", "() を [] に置き換える（カーソルは () の内側）", "(fo|o) → [|foo]" },
	{ "surround", "srtt", "タグを別のタグに置き換える（カーソルはタグの内側）", "<b>fo|o</b> → <i>|foo</i>" },
	{ "surround", "sdn\"", "右側にある次の \"\" を消す（カーソルが外でも可）", "|x \"foo\" → x |foo" },
	{ "surround", "sdl\"", "左側にある前の \"\" を消す（カーソルが外でも可）", "\"foo\" x| → |foo x" },
	{ "surround", "srn\"'", "右側の次の \"\" を '' に置き換える", "|x \"foo\" → x '|foo'" },
	{ "surround", "sf\" / sb\"", "閉じ / 開きの \" へ移動（カーソルは \"\" の内側）", "\"fo|o\" → \"foo|\"  /  |\"foo\"" },
	{ "surround", "sfn\" / sbl\"", "右 / 左にある \"\" の近い側へ移動（カーソルが外でも可）", "|x \"foo\" → x |\"foo\"  /  \"foo\" x| → \"foo|\" x" },
	{ "surround", "sc\"", "周りの \"\" をハイライト（カーソルは内側）", "\"fo|o\" → \"\" が光る" },

	-- テキストオブジェクト（d/c/y/v/sa の後に使う。i=内側, a=外側込み）
	-- 引用符系は、カーソルが外でも同じ行の右側にあればそこへ飛んで効く。括弧・タグは内側にいる必要がある
	{ "textobj", "ci\"", "\"\" の中身を消して入力（カーソルは内側か、行内の左側）", "\"fo|o\" → \"|\"  /  |x = \"foo\" → x = \"|\"" },
	{ "textobj", "da\"", "\"\" ごと消す（a\" は後ろの空白も含む）", "x \"fo|o\" y → x |y" },
	{ "textobj", "ci( / cib", "() の中身を書き換え（カーソルは () の内側）", "f(a|, b) → f(|)" },
	{ "textobj", "ci{ / ciB", "{} の中身を書き換え（複数行でも可）", "{ a|: 1 } → {|}" },
	{ "textobj", "ci[", "[] の中身を書き換え", "[1, |2] → [|]" },
	{ "textobj", "cit", "タグの中身を書き換え（カーソルはタグの内側）", "<b>fo|o</b> → <b>|</b>" },
	{ "textobj", "dat", "タグごと消す", "x <b>fo|o</b> → x |" },
	{ "textobj", "ciw", "単語を書き換え（カーソルは単語のどこでも）", "foo.b|ar() → foo.|()" },
	{ "textobj", "daw", "単語を後ろの空白ごと消す", "a fo|o b → a |b" },
	{ "textobj", "ciW", "空白区切りの塊を書き換え", "x a.b|-c y → x | y" },
	{ "textobj", "dip / dap", "段落を消す（dap は後ろの空行も）", "段落内のどこかで dap → 段落と空行が消える" },
	{ "textobj", "yi\"", "\"\" の中身をコピー（カーソルは動かない）", "\"fo|o\" → foo をコピー" },
	{ "textobj", "vi( → i(", "() の中身を選択、もう一度 i( で外側の () へ広がる", "f(g(|x)) → [x] → [g(x)]" },

	-- 移動（before → after でカーソルの動きを表す）
	{ "motion", "f{c} / F{c}", "行内で右 / 左の文字 c へ", "|foo(bar) で f( → foo|(bar)" },
	{ "motion", "t{c} / T{c}", "行内で文字 c の手前へ（dt) で ) の手前まで消す）", "|foo(bar) で t( → fo|o(bar)" },
	{ "motion", ", / :", "f/t の繰り返し（逆 / 順）※ ; と : を入れ替え済み", "|a,b,c で f, → a|,b,c → : → a,b|,c" },
	{ "motion", "M (= %)", "対応する括弧へジャンプ（行内なら右側の括弧に飛んでから）", "|(a (b)) → (a (b)|)" },
	{ "motion", "w / b", "次 / 前の単語頭", "foo |bar baz → w → foo bar |baz" },
	{ "motion", "e / ge", "単語末 / 前の単語末", "f|oo bar → e → fo|o bar" },
	{ "motion", "W / B / E", "空白区切りで単語移動（. や - を飛ばす）", "|a.b c → W → a.b |c" },
	{ "motion", "0 / ^ / $", "行頭 / 最初の非空白 / 行末", "  fo|o → ^ →   |foo" },
	{ "motion", "gg / G / {n}G", "先頭行 / 最終行 / n 行目", "42G → 42 行目へ" },
	{ "motion", "{ / }", "前 / 次の空行（段落の境目）", "段落の途中 → } → 段落の下の空行" },
	{ "motion", "H / L", "画面の上端 / 下端の行へ", "画面内でカーソルだけ動く" },
	{ "motion", "zz / zt / zb", "カーソル行を画面中央 / 上 / 下へ（カーソルは動かない）", "画面がスクロールする" },
	{ "motion", "<C-d> / <C-u>", "半画面下 / 上", "" },
	{ "motion", "* / #", "カーソル下の単語を前方 / 後方検索", "|foo ... foo → * → foo ... |foo" },
	{ "motion", "<C-o> / <C-i>", "ジャンプ履歴を戻る / 進む（gd や G の前の位置へ）", "gd で飛んだ後 <C-o> → 元の位置" },
	{ "motion", "g; / g,", "変更した箇所を戻る / 進む", "編集後よそへ移動 → g; → 最後に編集した位置" },
	{ "motion", "gi", "最後に挿入した位置で挿入モード", "" },
	{ "motion", "gv", "直前の選択範囲を再選択", "" },
	{ "motion", "`. / ``", "最後の変更位置 / 直前のジャンプ元", "" },
	{ "motion", "m{a} / `{a}", "マークを付ける / マークへ戻る", "ma → 移動 → `a で戻る" },
	{ "motion", "[d / ]d", "前 / 次の診断へ", "" },
	{ "motion", "gd / gr", "定義へ / 参照一覧（LSP、カーソルはシンボル上）", "" },

	-- 編集
	{ "edit", "gcc / gc{motion}", "行 / 範囲をコメントトグル", "gcip → 段落をコメント" },
	{ "edit", ".", "直前の変更を繰り返す", "ciw → bar<Esc> → 別の単語で . → bar に" },
	{ "edit", "J / gJ", "次の行を連結（gJ は空白なし）", "fo|o\\nbar → foo| bar" },
	{ "edit", "~ / gUiw / guiw", "大小反転 / 単語を大文字 / 小文字", "fo|o → gUiw → |FOO" },
	{ "edit", ">> / << / =ip", "インデント増 / 減 / 段落を整形", "" },
	{ "edit", "xp / ddp", "文字 / 行を入れ替え", "a|bc → xp → ac|b" },
	{ "edit", "<C-a> / <C-x>", "数値を増 / 減（カーソルが数値より左でも行内なら可）", "|x = 9 → x = 1|0" },
	{ "edit", "q{a} ... q / @{a} / @@", "マクロ記録 / 実行 / 再実行", "" },
	{ "edit", ":s/a/b/g", "行内置換（%s で全体）", "" },
	{ "edit", "zR / zM / za", "全展開 / 全折りたたみ / カーソル位置をトグル", "" },
}

local M = {}

function M.open()
	local items = {}
	for _, e in ipairs(entries) do
		local cat, keys, desc, ex = unpack(e)
		items[#items + 1] = {
			text = ("%-9s %-22s %s  %s"):format(cat, keys, desc, ex),
			preview = { text = ("%s\n\n%s\n\n%s\n\n( | = カーソル位置 )"):format(keys, desc, ex) },
		}
	end
	Snacks.picker({
		title = "Cheatsheet",
		items = items,
		format = "text",
		preview = "preview",
		layout = { preset = "vertical" },
		confirm = "close",
	})
end

return M
