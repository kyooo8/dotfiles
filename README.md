# dotfiles

[![macOS](https://github.com/kyooo8/dotfiles/actions/workflows/macOS.yml/badge.svg)](https://github.com/kyooo8/dotfiles/actions/workflows/macOS.yml)
[![Ubuntu](https://github.com/kyooo8/dotfiles/actions/workflows/ubuntu.yml/badge.svg)](https://github.com/kyooo8/dotfiles/actions/workflows/ubuntu.yml)

macOSとUbuntu用の個人的な開発環境設定ファイル集です。

## インストール

インストールスクリプトを実行：

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/kyooo8/dotfiles/main/.config/yadm/install.sh)"
```

**途中で失敗したら、同じコマンドをもう一度実行してください。** clone 済みなら最新を取得して bootstrap だけをやり直します。

- macOS で Command Line Tools が入っていない場合は、インストールのダイアログを出して止まります。インストールが終わったら同じコマンドを再実行してください。
- Ubuntu で git が入っていない場合は、apt で自動的にインストールします（curl は事前に必要です: `sudo apt update && sudo apt install -y curl`）。

macOS / Ubuntu の両方で zsh へのシェル切り替えまで自動化されます。`chsh` がパスワード入力を求めることがあるため、完了後はログアウト／ログイン（またはターミナルを再起動）して新しい zsh が有効になっているか確認してください。

- 開始直後に sudo のパスワードを1回聞かれます。macOS では管理者(admin)ユーザーである必要があります。
- `/Applications` に既に同じアプリがある場合（会社支給の Mac に入っている Notion など）、その cask だけ `brew bundle` が失敗することがあります。アプリ自体は使えるので無視して構いません。

## スクリプトが終了したら以下を実行

- Gitのユーザー情報を設定

    ```bash
    ~/.config/yadm/setup-gitconfig-local
    ```

- vendorリポジトリを`~/dev/vendor/`にclone（`.gitconfig`と`.zshrc`が参照している）

    ```bash
    mkdir -p ~/dev/vendor
    git clone https://github.com/junegunn/fzf-git.sh.git ~/dev/vendor/fzf-git.sh
    git clone https://github.com/catppuccin/delta.git ~/dev/vendor/catppuccin-delta
    ```

- GitHub へ push できるように SSH 鍵を作成して登録（`.gitconfig` で push だけ SSH に書き換えているため、鍵がないと push に失敗する）

    ```bash
    ssh-keygen -t ed25519
    gh auth login
    ```

    `gh auth login` で SSH を選ぶと公開鍵をアップロードできます。

- mise管理のツールをインストール
    ```bash
    mise install
    ```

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
