#!/usr/bin/env bash
# dotfiles のインストールスクリプト。
# 初回は yadm clone + bootstrap、clone 済みなら pull + bootstrap を実行する。
# 途中で失敗しても同じコマンドを再実行すればよい。
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/kyooo8/dotfiles/main/.config/yadm/install.sh)"
#
# DOTFILES_BRANCH を指定すると、そのブランチを clone する（CI 用）。
set -euo pipefail

repo_url="${DOTFILES_REPO_URL:-https://github.com/kyooo8/dotfiles.git}"
branch="${DOTFILES_BRANCH:-}"
yadm_url="https://raw.githubusercontent.com/yadm-dev/yadm/master/yadm"
yadm_repo="${XDG_DATA_HOME:-$HOME/.local/share}/yadm/repo.git"

# yadm は clone に git を使うため、先に git を用意する。
case "$(uname -s)" in
  Darwin)
    if ! xcode-select -p >/dev/null 2>&1; then
      echo "[Step] Command Line Tools をインストールします"
      echo "       表示されたダイアログでインストールを進めてください。完了すると自動で続きを実行します"
      xcode-select --install || true
      until xcode-select -p >/dev/null 2>&1; do
        sleep 5
      done
    fi
    ;;
  Linux)
    if ! command -v git >/dev/null 2>&1; then
      echo "[Step] git をインストールしています"
      sudo apt update
      sudo apt install -y git
    fi
    ;;
esac

# yadm が無ければ一時的にダウンロードする。PATH に追加して bootstrap からも使えるようにする。
if ! command -v yadm >/dev/null 2>&1; then
  yadm_dir=$(mktemp -d)
  trap 'rm -rf "$yadm_dir"' EXIT
  curl -fsSL "$yadm_url" -o "$yadm_dir/yadm"
  chmod +x "$yadm_dir/yadm"
  export PATH="$yadm_dir:$PATH"
fi

if [ -d "$yadm_repo" ]; then
  echo "[Info] clone 済みのため、最新を取得して bootstrap を再実行します"
  if ! yadm pull --ff-only; then
    echo "[Warn] yadm pull に失敗しました。手元の状態のまま bootstrap を実行します"
  fi
  yadm bootstrap
else
  if [ -n "$branch" ]; then
    yadm clone -b "$branch" "$repo_url" --bootstrap
  else
    yadm clone "$repo_url" --bootstrap
  fi
fi

# 新しい設定を読み込んだ zsh に切り替える。
if [ -t 0 ] && [ -t 1 ] && command -v zsh >/dev/null 2>&1; then
  echo "[Info] 新しい設定で zsh を起動します"
  exec zsh -l
fi
