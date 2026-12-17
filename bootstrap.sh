#!/bin/bash

# Set up a new host: check the prerequisites, clone the repository or update
# an existing checkout, then run the installer. Without arguments the
# installer shows its checklist; any arguments are passed to it instead.
#
#   curl -fsSL https://raw.githubusercontent.com/d0u9/.dot/master/bootstrap.sh | bash
#   DOT_DIR=~/src/dot bash bootstrap.sh       choose the checkout location
#   DOT_REPO=URL bash bootstrap.sh            clone from another remote
#   bash bootstrap.sh zsh nvim                install without the checklist

# Keep the profile registry available before clone, including for offline help.
# Each row is a profile name followed by its installer specs.
install_profiles() {
    local minimal='bash cli'
    printf '%s\n' "linux-minimal $minimal" "linux-server $minimal age eza jq mise: zellij"
}

install_usage() {
    local name apps
    printf 'Usage: %s [OPTIONS] [APP[:ITEM,...] ...]\n\nProfiles (Linux only):\n' "$1"
    while read -r name apps; do
        printf '  %-20s %s\n' "$name" "$apps"
    done <<< "$(install_profiles)"
    printf '%s\n' '
Options:
  -h, --help           Show this help
  --profile NAME       Preselect apps in the checklist
  -m                   Open the default checklist
  -a                   Install all apps
  -l                   List available apps (* = installed)
  -u                   Update installed apps
  -r APP...            Uninstall apps
  -p APP...            Delete generated app data

Without arguments, review a pending installation or choose apps.
APP: selects no optional items. A bare app with items opens a checklist
on a terminal, otherwise it uses saved choices or first-install defaults.
Unticking an app does not uninstall it. Use -r to uninstall.

Examples:'
    printf '  %s --profile linux-server\n  %s bash cli\n  %s -u\n' "$1" "$1" "$1"
}

# Shared with the installer. This file must also work before the checkout exists.
package_manager() {
    local manager
    local -a linux_managers=(apt-get dnf microdnf pacman apk)
    case ${1:-all} in
        all)
            case $OSTYPE in
                linux*) set -- "${linux_managers[@]}" brew ;;
                *) set -- brew "${linux_managers[@]}" ;;
            esac ;;
        linux) set -- "${linux_managers[@]}" ;;
    esac
    for manager in "$@"; do
        if command_exist "$manager"; then echo "$manager"; return; fi
    done
    return 1
}

# Run a system package manager as root when it requires that. Homebrew is
# deliberately handled outside this helper and must never run through sudo.
run_privileged() {
    if [ "$EUID" -eq 0 ]; then
        "$@"
    elif command_exist sudo; then
        sudo "$@"
    else
        error "sudo is required to run $1"
        return 1
    fi
}

package_install() {
    local manager=$1
    shift
    case $manager in
        brew) brew install "$@" ;;
        apt-get|dnf|microdnf) run_privileged "$manager" install -y "$@" ;;
        pacman) run_privileged pacman -S --needed --noconfirm "$@" ;;
        apk) run_privileged apk add "$@" ;;
        *) return 1 ;;
    esac
}

bootstrap_manager() {
    case $OSTYPE in
        darwin*)
            package_manager brew || {
                error "Install Homebrew from https://brew.sh/ and add brew to PATH, then rerun bootstrap."
                return 1
            } ;;
        linux*) package_manager linux || echo manual ;;
        *) error "Unsupported system: $OSTYPE"; return 1 ;;
    esac
}

# The standalone script is the only prerequisite manifest available before clone.
# Each row names a package followed by the commands it supplies.
prerequisites() {
    local manager=$1 tool
    for tool in git curl tar gzip unzip grep sed; do require_tools "$tool" "$tool"; done
    case $manager in
        apt-get) require_tools xz-utils xz ;;
        *) require_tools xz xz ;;
    esac
    require_tools gawk awk
    require_tools findutils find
    require_tools coreutils basename cat chmod cp cut dirname ln mkdir mktemp mv readlink rm sort stat tr uname
    if ! command_exist shasum; then require_tools coreutils sha256sum; fi
    if [[ $OSTYPE == linux* && ! -s /etc/ssl/certs/ca-certificates.crt &&
          ! -s /etc/pki/tls/certs/ca-bundle.crt && ! -s /etc/ssl/cert.pem ]]; then
        missing+=(ca-certificates)
    fi
}

# Collect each package once in the caller's local array (Bash 3.2).
require_tools() {
    local package=$1 tool
    shift
    for tool in "$@"; do
        command_exist "$tool" && continue
        echo "  $tool ($package)" >&2
        [[ " ${missing[*]-} " == *" $package "* ]] || missing+=("$package")
    done
}

confirm_default_no() {
    local answer
    printf '%s [y/N] ' "$1" >&2
    { read -r answer </dev/tty; } 2>/dev/null || return 1
    [[ $answer == [yY] || $answer == [yY][eE][sS] ]]
}

bootstrap_check() {
    local manager=$1
    local -a missing=()
    prerequisites "$manager"
    [ "${#missing[@]}" -gt 0 ] || return 0
    error "Missing packages ($manager): ${missing[*]}"
    [ "$manager" != manual ] || return 1
    # Preview the same commands without invoking a package manager.
    (
        run_privileged() { if (( EUID )); then printf 'sudo '; fi; echo "$*"; }
        brew() { echo "brew $*"; }
        bootstrap_install "$manager" "${missing[@]}"
    ) >&2
    if (( EUID )) && [[ $manager != brew ]] && ! command_exist sudo; then
        error "Install the listed packages as root, then rerun bootstrap."
        return 1
    fi
    if ! confirm_default_no "Install missing packages?"; then
        error "Install the listed packages manually, then rerun bootstrap."
        return 1
    fi
    bootstrap_install "$manager" "${missing[@]}" </dev/null || return 1
    missing=()
    prerequisites "$manager"
    if (( ${#missing[@]} )); then error "Still missing: ${missing[*]}"; return 1; fi
}

bootstrap_install() {
    if [[ $1 == apt-get ]]; then run_privileged apt-get update || return 1; fi
    package_install "$@"
}

# The standalone bootstrap hands the lock to install.sh via exec (same PID).
install_lock() {
    local owner=
    install_lock_path=${XDG_STATE_HOME:-$HOME/.local/state}/dot/install.lock
    (umask 077; mkdir -p -- "${install_lock_path%/*}") || return 1
    if [[ -e $install_lock_path || -L $install_lock_path ]]; then
        [[ -f $install_lock_path && ! -L $install_lock_path ]] || return 1
        IFS= read -r owner < "$install_lock_path" || :
        if [[ $owner == "$$" && ${DOT_INSTALL_OWNER:-} == "$$" ]]; then
            unset DOT_INSTALL_OWNER
        elif [[ $owner =~ ^[1-9][0-9]*$ ]] && kill -0 "$owner" 2>/dev/null; then
            error "Installation already running (PID $owner)"
            return 1
        else
            confirm_default_no "Remove stale installation lock $install_lock_path?" || return 1
            rm -- "$install_lock_path" || return 1
            owner=
        fi
    fi
    if [[ -z $owner ]]; then
        (umask 077; set -C; echo "$$" > "$install_lock_path") || return 1
    fi
    trap 'if [[ $(<"$install_lock_path") == "$$" ]]; then rm -- "$install_lock_path"; fi' EXIT
}

checkout_verify() {
    [[ ! -L $2 && -d $2/.git && $(git -C "$2" config --get remote.origin.url) == "$1" ]] ||
        { error "Unexpected or incomplete checkout at $2. Left untouched."; return 1; }
}

private_directory() {
    local mode
    if [[ ! -e $1 && ! -L $1 ]]; then mkdir -m 700 -- "$1" || return 1; fi
    [[ -d $1 && -O $1 && ! -L $1 ]] || return 1
    case $OSTYPE in
        darwin*) mode=$(stat -f %Lp "$1") ;;
        *) mode=$(stat -c %a -- "$1") ;;
    esac
    [[ $mode == 700 ]]
}

# Stage on the destination filesystem. Never clean another run's files.
checkout_clone() (
    local url=$1 dest=$2 parent stage tmp
    parent=$(dirname -- "$dest") || return 1
    mkdir -p -- "$parent" || return 1
    stage=$parent/.dot-tmp/bootstrap
    private_directory "${stage%/*}" && private_directory "$stage" ||
        { error "Expected private staging directories under $parent"; return 1; }
    tmp=$(mktemp -d "$stage/${dest##*/}.XXXXXX") || return 1
    trap 'if [[ -d $tmp ]]; then rm -rf -- "$tmp"; fi' EXIT
    git clone "${@:3}" -- "$url" "$tmp" || return 1
    checkout_verify "$url" "$tmp" || return 1
    [[ ! -e $dest && ! -L $dest ]] || return 1
    mv -n -- "$tmp" "$dest" && [[ ! -e $tmp ]]
)

checkout_update() {
    local url=$1 dest=${2%/}
    if [[ -e $dest || -L $dest ]]; then
        checkout_verify "$url" "$dest" || return 1
        git -C "$dest" pull --ff-only origin
    else
        checkout_clone "$url" "$dest" "${@:3}"
    fi
}

bootstrap_main() {
    local manager
    case ${1:-} in
        -h|--help) install_usage "bash bootstrap.sh"; return ;;
    esac
    manager=$(bootstrap_manager)
    bootstrap_check "$manager" || { error "Prerequisites incomplete. Check the package manager before retrying."; return 1; }
    DOT_DIR=${DOT_DIR:-$HOME/.dot}
    DOT_REPO=${DOT_REPO:-https://github.com/d0u9/.dot.git}
    install_lock
    checkout_update "$DOT_REPO" "$DOT_DIR"
    export DOT_INSTALL_OWNER=$$
    exec "$DOT_DIR/install.sh" "$@"
}

# The installer sources this file for the package functions only.
if [[ ${BASH_SOURCE[0]:-$0} == "$0" ]]; then
    set -euo pipefail
    command_exist() { command -v "$1" >/dev/null 2>&1; }
    error() { echo "bootstrap: $*" >&2; }
    bootstrap_main "$@"
fi
