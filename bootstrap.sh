#!/bin/bash

# Set up a new host: check the prerequisites, clone the repository or update
# an existing checkout, then run the installer. Without arguments the
# installer shows its checklist; any arguments are passed to it instead.
#
#   curl -fsSL https://raw.githubusercontent.com/d0u9/.dot/master/bootstrap.sh | bash
#   DOT_DIR=~/src/dot bash bootstrap.sh       choose the checkout location
#   DOT_REPO=URL bash bootstrap.sh            clone from another remote
#   bash bootstrap.sh zsh nvim                install without the checklist

# Shared with the installer. This file must also work before the checkout exists.
package_manager() {
    local manager
    local -a linux_managers=(apt-get dnf microdnf pacman apk)
    case ${1:-all} in
        all) set -- brew "${linux_managers[@]}" ;;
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
    require_tools coreutils basename cat chmod cp cut dirname ln mkdir mktemp mv readlink rm sort tr uname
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

bootstrap_confirm() {
    local answer
    printf "Install missing packages? [y/N] " >&2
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
    if ! bootstrap_confirm; then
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

bootstrap_main() {
    local manager
    manager=$(bootstrap_manager)
    bootstrap_check "$manager"
    DOT_DIR=${DOT_DIR:-$HOME/.dot}
    DOT_REPO=${DOT_REPO:-https://github.com/d0u9/.dot.git}
    if [ -d "$DOT_DIR/.git" ]; then
        git -C "$DOT_DIR" pull --ff-only
    else
        git clone "$DOT_REPO" "$DOT_DIR"
    fi
    [ $# -gt 0 ] || set -- -m
    exec "$DOT_DIR/install.sh" "$@"
}

# The installer sources this file for the package functions only.
if [[ ${BASH_SOURCE[0]:-$0} == "$0" ]]; then
    set -euo pipefail
    command_exist() { command -v "$1" >/dev/null 2>&1; }
    error() { echo "bootstrap: $*" >&2; }
    bootstrap_main "$@"
fi
