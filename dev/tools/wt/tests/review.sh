#!/usr/bin/env bash
set -euo pipefail
WT_BIN="$(cd "$(dirname "$0")/../bin" && pwd)/wt"
tmp=$(mktemp -d)
tmp=$(cd "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
export PATH="$(dirname "$WT_BIN"):$tmp/bin:$PATH"
export OPEN_LOG="$tmp/opened"
repo="$tmp/repo with spaces"
mkdir -p "$HOME" "$tmp/bin" "$repo"
git init -q "$repo"
cd "$repo"
git config user.name Test
git config user.email test@example.com
git commit -qm initial --allow-empty
commit=$(git rev-parse HEAD)
branches=$(git for-each-ref refs/heads)
git tag for-review
git config --local wt.setup 'touch setup-ran'
printf 'local config\n' > mise.toml
name="review-${commit:0:12}"
root="$HOME/dev/.worktrees/repo with spaces"
target="$root/$name"

cat > "$tmp/bin/herdr" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "$1 $2" in
  'worktree list') printf '{"result":{"worktrees":[]}}\n' ;;
  'worktree open')
    [ "$3" = --cwd ] && [ "$5" = --path ] && [ "$7" = --label ] || exit 1
    [ -f "$6/.git" ] && [ "${6##*/}" = "$8" ] || exit 1
    printf '%s\n' "$6" >> "$OPEN_LOG"
    ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/herdr"

eval "$(wt shell-init)"
mkdir -p "$target"
if wt review for-review > "$tmp/error" 2>&1; then
  echo 'accepted a non-review directory' >&2; exit 1
fi
rmdir "$target"
wt review for-review
[ "$PWD" = "$repo" ]
[ "$(git -C "$target" rev-parse HEAD)" = "$commit" ]
[ -z "$(git -C "$target" branch --show-current)" ]
[ "$(git for-each-ref refs/heads)" = "$branches" ]
[ ! -e "$target/setup-ran" ]
[ ! -e "$target/mise.toml" ]
[[ "$(wt list)" == *'[review]'* ]]

wt review "$commit"
[ "$(< "$OPEN_LOG")" = "$target"$'\n'"$target" ]
wt "$name"
[ "$PWD" = "$target" ]
touch notes
if wt bye . > "$tmp/error" 2>&1; then
  echo 'removed dirty review' >&2; exit 1
fi
[ -f notes ]
rm notes

git switch -qc review-save
if wt bye . > "$tmp/error" 2>&1; then
  echo 'removed review switched to a branch' >&2; exit 1
fi
git switch -q --detach "$commit"
git commit -qm local --allow-empty
saved_commit=$(git rev-parse HEAD)
if wt bye . > "$tmp/error" 2>&1; then
  echo 'removed review with a new commit' >&2; exit 1
fi
[ "$(git rev-parse HEAD)" = "$saved_commit" ]
git branch -f review-save HEAD
git switch -q --detach "$commit"
wt bye .
[ "$PWD" = "$repo" ]
[ ! -e "$target" ]
[ "$(git rev-parse review-save)" = "$saved_commit" ]
echo 'review tests passed'
