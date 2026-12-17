#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_STATE_HOME="$tmp/state"
mkdir -p "$HOME" "$tmp/apps/first" "$tmp/apps/second"
cp bootstrap.sh install.sh "$tmp/"
ln -s "$PWD/apps/shell" "$tmp/apps/shell"
cd "$tmp"
state=$XDG_STATE_HOME/dot
echo 'post() { echo first >> "$HOME/log"; }' > apps/first/app.sh
cat > apps/second/app.sh <<'APP'
items=(one:on)
item_install() { return 1; }
post() { test -f "$HOME/ready"; }
APP
if bash install.sh first second: > /dev/null 2>&1; then exit 1; fi
[[ $(<"$state/pending") == second: && ! -e $state/install.lock ]]
[[ $(awk '{print $1}' "$state/apps") == first ]]
touch "$HOME/ready"
bash install.sh second: >/dev/null
[[ ! -e $state/pending && $(<"$HOME/log") == first ]]
if bash install.sh second:one >/dev/null 2>&1; then exit 1; fi
[[ $(awk '$1=="second" {print NF}' "$state/apps") == 1 ]]
echo "$$" > "$state/install.lock"
if bash install.sh first >/dev/null 2>&1; then exit 1; fi
[[ $(<"$state/install.lock") == "$$" && $(<"$HOME/log") == first ]]
rm "$state/install.lock"
DOT_DIR=$PWD
source apps/shell/apps.sh
confirm_default_no() { return 0; }
ln() { return 1; }
echo original > "$HOME/file"
if link_config "$PWD/install.sh" "$HOME/file" 2>/dev/null; then exit 1; fi
[[ $(<"$HOME/file") == original && ! -e $HOME/file.bk ]]
mkdir "$HOME/foreign checkout"
if app_git "$HOME/foreign checkout https://example.org/plugin" uninstall >/dev/null; then exit 1; fi
[[ -d "$HOME/foreign checkout" ]]
unset -f ln
git init -q "$tmp/origin"
git -C "$tmp/origin" -c user.name=alice -c user.email=alice@example.org commit -qm initial --allow-empty
dest="$HOME/new checkout"
if checkout_update "$tmp/missing" "$dest" 2>/dev/null; then exit 1; fi
[[ ! -e $dest && -z $(ls -A "$HOME/.dot-tmp/bootstrap") ]]
checkout_update "$tmp/origin" "$dest"
checkout_update "$tmp/origin" "$dest"
checkout_verify "$tmp/origin" "$dest"
if checkout_update "$tmp/other" "$dest"; then exit 1; fi
# Exercise the real piped entry and lock handoff without a package manager.
cp bootstrap.sh install.sh "$tmp/origin/"
mkdir "$tmp/origin/apps"
ln -s "$tmp/apps/shell" "$tmp/origin/apps/shell"
cp -R apps/first "$tmp/origin/apps/"
git -C "$tmp/origin" add -- apps bootstrap.sh install.sh
git -C "$tmp/origin" -c user.name=alice -c user.email=alice@example.org commit -qm installer
rm "$state/pending"
(
    export DOT_REPO="$tmp/origin" DOT_DIR="$tmp/fresh"
    { echo 'brew() { return 1; }; xz() { return 1; }'; cat bootstrap.sh; } | bash -s -- first
    [[ ! -e $state/install.lock && ! -e $state/pending ]]
    [[ $(wc -l < "$HOME/log") -eq 2 ]]
)
echo 'missing' >> "$state/apps"
if bash install.sh -u >/dev/null 2>&1; then exit 1; fi
[[ $(wc -l < "$HOME/log") -eq 3 && ! -e $state/pending ]]
echo 'Recovery checks passed'
