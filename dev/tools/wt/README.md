# wt

git worktreeを `~/dev/.worktrees/` 配下にまとめて、一覧・移動・削除を簡単にするための薄いラッパー。herdr前提。

## 背景

worktreeをブランチごとに作って消すのは、ディレクトリが増え続けて片付けが手間になる。
固定名のスロットを使い回す方式も試したが、名前自体に意味はなく、数を制限する理由もなかった。
今はディレクトリ名を `<リポジトリ名>/<ブランチ名>`（ブランチ名の`/`は`_`に変換）にし、代わりに一覧・インタラクティブな切り替え・安全な削除で管理の手間を減らす。

## 使い方

bash / zsh の設定ファイル（`~/.bashrc` / `~/.zshrc`）で、`wt` の PATH 設定の後に追加する。

```sh
eval "$(wt shell-init)"
```

現在のシェルでもこの行を実行すれば有効になる。

```sh
# 対象リポジトリのディレクトリで実行する
wt hi feature/foo            # ~/dev/.worktrees/<repo>/feature_foo にworktreeを作成/切り替え
wt hi --no-setup feature/foo # 作成時のセットアップを今回だけスキップ
wt review origin/feature/foo # detached HEAD でレビュー用の worktree を開く
wt feature/foo               # このリポジトリのworktreeに移動（ディレクトリ名かブランチ名で指定）
wt                            # 既存worktreeを一覧から選んで移動
wt bye feature/foo            # ディレクトリ名でもブランチ名でも指定できる
wt bye .                      # 今いるworktreeを削除する
wt list                       # 全worktreeの状態を一覧表示
wt --help
```

`wt <name>` はメインのチェックアウトやその配下、同じリポジトリのworktreeから使える。
対象が未作成、または別リポジトリのworktreeならエラーにし、移動しない。
worktreeは全リポジトリで共有する一つの場所（`~/dev/.worktrees/`）にまとめる。
引数なしの `wt` はリポジトリを問わず全worktreeから選べる（シェル連携が必要）。
シェル連携なしの `wt <name>` は移動先のパスを出力する。

`wt bye .` はworktreeのルートやその配下から使える。メインのチェックアウトでは削除を拒否する。
通常の削除と同じ安全確認を行い、シェル連携が有効なら削除成功後にメインのチェックアウトへ移動する。

herdrの表示ラベルには変換後のブランチ名（例: `feature_foo`）を使う。
既存の旧形式のworktreeも一覧・移動・削除の対象になるが、自動移行はしない。
`wt bye` で名前が重複する場合は `wt bye <repo>/feature_foo` のように指定する。
`feature/foo` と `feature_foo` のように変換後の名前が衝突する場合、`wt hi` は既存の別ブランチを置き換えずエラーにする。

`wt hi` は次の順で動く。

1. `~/dev/.worktrees/<リポジトリ名>/<ブランチ名>` が既にあり、Herdr で開かれていなければ、そのworktreeをそのまま開いて終了する（未コミットの変更・未pushのコミットも保持する）
2. 作成・作り直しの前に、対応するリモート追跡ブランチがあれば、取得済みの情報でローカルブランチを作成・更新する。分岐している場合や、チェックアウト中で更新できない場合はエラーになる
3. 既存のworktreeを作り直す場合、未コミットの変更・未pushのコミットがないか確認する
   - どちらかあれば**削除を拒否して終了**する（取り返しのつかない削除を防ぐ）
   - upstream がなくても、HEAD がリモート追跡ブランチに含まれる場合や、設定済みの upstream が `[gone]` の場合は削除できる
4. worktreeを作成した場合、`wt hi` を実行したチェックアウトの `mise.toml` をコピーし、設定があればセットアップを実行する（`.claude/settings.local.json` はworktreeでもメインチェックアウトのものを自動で見るのでコピー不要）

## レビュー用の worktree

`wt review <ref>` は、Git の `worktree add --detach` で指定コミットをチェックアウトし、Herdr で開く。ローカルブランチは作成・移動せず、`mise.toml` のコピーや `wt.setup` も行わない。ブランチ名・タグ・コミット SHA などを指定できるが、自動 fetch はしない。

```sh
git fetch origin
wt review origin/feature/foo
wt list                     # review-<SHAの先頭12桁> に [review] が付く
wt review-0123456789ab      # 実際の表示名で現在のシェルも移動（シェル連携が必要）
wt bye .                    # レビュー用worktreeの中で実行して片付ける
```

同じコミットを指定すると既存のレビュー用worktreeを再利用する。読み取り専用ではないが、`wt bye` は未コミットの変更がある場合や、HEAD が元のコミットから移動した場合、ブランチに切り替えた場合は削除を拒否する。

## 作成時のセットアップ

リポジトリごとに一度、ローカル Git 設定に登録する。依存関係を入れる例（どれか一つ）：

```sh
git config --local wt.setup 'npm ci'
git config --local wt.setup 'pnpm install --frozen-lockfile'
git config --local wt.setup 'mise install'
```

`wt hi` がworktreeを作成・作り直したときだけ、新しいworktreeを作業ディレクトリにして Bash で実行する。既存worktreeをそのまま開き直すだけなら実行しない。`WT_SOURCE` は `wt hi` を呼んだ側のチェックアウトのルート。依存関係がコピー元と同じだとわかっている場合は、インストールの代わりに次のようにコピーすることもできる。

```sh
git config --local wt.setup 'cp -R "$WT_SOURCE/node_modules" ./node_modules'
```

ロックファイルが違うブランチや、symlink・ネイティブ依存を含む構成では、コピーよりパッケージマネージャーでのインストールを推奨。設定はブランチから読み込まないが、インストールコマンド自体は新しいブランチのスクリプトを実行することがあるため、信頼できないブランチでは `wt hi --no-setup <branch>` を使う。失敗時はworktreeを残してエラーを返すので、その中でコマンドを手動で再実行できる。自動実行を解除するには `git config --local --unset wt.setup`。

## 既知の制約

- herdr専用（通常作成は `herdr worktree create`、レビュー用は `git worktree add --detach` と `herdr worktree open` を使う）。herdrがない環境は未対応
- 削除は `herdr worktree list` から開いている workspace ID を逆引きする。ID がない場合は `git worktree remove` を使う
