#!/bin/bash
set -euo pipefail
DOT_DIR=$(cd "$(dirname "$0")/../.." && pwd)
source "$DOT_DIR/apps/shell/install.sh"

info() { :; }
error() { echo "$*" >&2; }
command_exist() { [[ $1 == "$available" || $1 == present ]]; }
run_privileged() { echo "$*"; }
brew() { echo "brew $*"; }
for available in brew apt-get dnf pacman apk; do
    case $available in
        brew) expected='brew install sample' ;;
        pacman) expected='pacman -S --needed --noconfirm sample' ;;
        apk) expected='apk add sample' ;;
        *) expected="$available install -y sample" ;;
    esac
    [[ $(pkg_install sample) == "$expected" ]]
    [[ -z $(pkg_install sample present) ]]
done

OSTYPE=darwin
available=apt-get
if bootstrap_manager 2>/dev/null; then exit 1; fi
available=brew
[[ $(bootstrap_manager) == brew ]]
OSTYPE=linux-gnu
available=microdnf
[[ $(bootstrap_manager) == microdnf ]]
[[ $(pkg_install sample) == 'microdnf install -y sample' ]]

OSTYPE=darwin
command_exist() { [[ $1 != xz || $installed == yes ]]; }
installed=no
confirm_default_no() { return 1; }
brew() { exit 2; }
if bootstrap_check brew 2>/dev/null; then exit 1; fi
confirm_default_no() { return 0; }
brew() { :; }
if bootstrap_check brew 2>/dev/null; then exit 1; fi
brew() { [[ $* == 'install xz' ]] || exit 1; installed=yes; }
bootstrap_check brew 2>/dev/null
[[ $installed == yes ]]
confirm_default_no() { exit 1; }
bootstrap_check brew

missing=()
command_exist() { [[ $1 != xz && $1 != cat && $1 != cut ]]; }
prerequisites apt-get 2>/dev/null
[[ ${missing[*]} == 'xz-utils coreutils' ]]
echo 'Package checks passed'
