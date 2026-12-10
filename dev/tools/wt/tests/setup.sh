#!/usr/bin/env bash
set -euo pipefail
WT_BIN="$(cd "$(dirname "$0")/../bin" && pwd)/wt"
tmp=$(mktemp -d)
tmp=$(cd "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
export PATH="$tmp/bin:$PATH"
repo="$tmp/repo with spaces"
mkdir -p "$HOME" "$tmp/bin" "$repo/node_modules"
git init -q "$repo"
cd "$repo"
git -c user.name=Test -c user.email=test@example.com commit -qm initial --allow-empty
printf 'dependency\n' > node_modules/example
printf 'mise\n' > mise.toml

cat > "$tmp/bin/herdr" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
operation="$1 $2"
shift 2
while [ "$#" -gt 0 ]; do
  case "$1" in
    --branch) branch="$2" ;;
    --cwd) repo="$2" ;;
    --path) target="$2" ;;
  esac
  shift 2
done
case "$operation" in
  'worktree create') git -C "$repo" worktree add -qb "$branch" "$target" ;;
  'worktree list') printf '{"result":{"worktrees":[]}}\n' ;;
  'worktree open') : ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/herdr"

git config --local wt.setup 'test -f mise.toml; cp -R "$WT_SOURCE/node_modules" ./node_modules; printf "%s\n" "$PWD" >> setup.log'
root="$HOME/dev/.worktrees/repo with spaces"
"$WT_BIN" hi feat/setup
[ "$(< "$root/feat_setup/setup.log")" = "$root/feat_setup" ]
[ "$(< "$root/feat_setup/node_modules/example")" = dependency ]
"$WT_BIN" hi feat/setup
[ "$(< "$root/feat_setup/setup.log")" = "$root/feat_setup" ]

"$WT_BIN" hi --no-setup feat/skip
[ -f "$root/feat_skip/.git" ]
[ ! -e "$root/feat_skip/setup.log" ]

git config --local wt.setup 'false; touch should-not-run'
if "$WT_BIN" hi feat/fail > "$tmp/output" 2>&1; then
  echo 'unexpected success for failed setup' >&2; exit 1
fi
[ -f "$root/feat_fail/.git" ]
[ ! -e "$root/feat_fail/should-not-run" ]
grep -F 'setup failed; worktree kept' "$tmp/output" >/dev/null
if grep -F 'Ready:' "$tmp/output" >/dev/null; then
  echo 'reported ready after failed setup' >&2; exit 1
fi

git config --local --unset wt.setup
"$WT_BIN" hi feat/unconfigured
[ -f "$root/feat_unconfigured/.git" ]
echo 'setup tests passed'
