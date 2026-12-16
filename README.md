# dotfiles

[![macOS](https://github.com/kyooo8/dotfiles/actions/workflows/macOS.yml/badge.svg)](https://github.com/kyooo8/dotfiles/actions/workflows/macOS.yml)
[![Ubuntu](https://github.com/kyooo8/dotfiles/actions/workflows/ubuntu.yml/badge.svg)](https://github.com/kyooo8/dotfiles/actions/workflows/ubuntu.yml)

macOSとUbuntu用の個人的な開発環境設定ファイル集です。

## インストール

次のコマンドを1つ実行するだけで、セットアップが最後まで進みます：

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/kyooo8/dotfiles/main/.config/yadm/install.sh)"
```

入力を求められるのは次のときだけです。最初の2つに答えたあとは、GitHub へのログインまで放置して構いません。

1. **最初**: sudo のパスワード（macOS では管理者(admin)ユーザーである必要があります）
2. **最初**: Git の `user.name` と `user.email`（設定済みなら聞かれません）
3. **最後**: GitHub へのログイン（ブラウザで認証します。git の push も HTTPS でこの認証情報を使います）

SSH で push したい環境（会社など）では、`~/.gitconfig.local` に次を書いてください：

```gitconfig
[url "git@github.com:"]
  insteadOf = https://github.com/
```

スクリプトがやること：

- macOS: Command Line Tools がなければインストールのダイアログを出し、完了を待って続きを実行します
- Ubuntu: git がなければ apt でインストールします（curl は事前に必要です: `sudo apt update && sudo apt install -y curl`）
- dotfiles を clone し、Homebrew と Brewfile のパッケージをインストールします
- `~/dev/vendor/` に vendor リポジトリ（fzf-git.sh、catppuccin/delta）を clone します
- `mise install` で mise 管理のツールをインストールします
- 最後に新しい設定を読み込んだ zsh を起動します

**途中で失敗したら、同じコマンドをもう一度実行してください。** clone 済みなら最新を取得して、続きをやり直します。

- `/Applications` に既に同じアプリがある場合（会社支給の Mac に入っている Notion など）、その cask だけ `brew bundle` が失敗します。残りの手順は続けて実行され、最後に失敗として報告されます。アプリ自体は使えるので無視して構いません。

## windowsの場合以下の対応を追加で行ってください

- JetBrainsMono Nerd Fontのインストール
    - https://www.nerdfonts.com/font-downloads
- Cica fontのインストール
    - https://github.com/miiton/Cica
- AutoHotKey v2のインストール
    - https://www.autohotkey.com/v2/
    - 設定の反映（`Documents/AutoHotKey`フォルダが無いとcpが失敗するので事前に作成しておく）
        ```bash
        cp ~/.config/windows/autohotkey/* /mnt/c/Users/[username]/Documents/AutoHotKey
        ```
- Weztermのインストール
    - https://wezterm.org/index.html
    - 設定の反映
        ```bash
        cp ~/.wezterm.lua /mnt/c/Users/[username]/
        ```
- win32yankインストール（クリップボード共有）
    - インストール
        ```bash
        mkdir -p ~/.local/bin
        curl -sLo /tmp/win32yank.zip https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip
        unzip -o /tmp/win32yank.zip win32yank.exe -d ~/.local/bin
        chmod +x ~/.local/bin/win32yank.exe
        rm /tmp/win32yank.zip
        ```

## 対応プラットフォーム

- macOS
- Ubuntu

GitHub Actionsにより両プラットフォームで自動テストを実行しています。
