#!/bin/bash
set -euo pipefail
DOT_DIR=$(cd "$(dirname "$0")/../.." && pwd)
source "$DOT_DIR/apps/shell/install.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
info() { :; }
error() { :; }
warn() { :; }
confirm_default_no() { exit 2; }
touch source
link_config source new
link_config source new
[[ $(readlink new) == source ]]
mkdir directory
echo original > file
ln -s file link
ln -s absent broken
ln -s absent file.bk
if link_config source file; then exit 1; fi
[[ -L file.bk && $(cat file) == original ]]
if link_config source file 0; then exit 1; fi
for target in directory link broken; do
    confirm_default_no() { return 1; }
    if link_config source "$target"; then exit 1; fi
    [[ ! -e $target.bk && ! -L $target.bk ]]
    confirm_default_no() { return 0; }
    link_config source "$target"
    [[ $(readlink "$target") == source ]]
done
[[ -d directory.bk && $(readlink link.bk) == file && $(readlink broken.bk) == absent ]]
echo 'Configuration replacement checks passed'
