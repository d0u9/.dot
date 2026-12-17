#!/bin/bash

# Shared installer helpers. $DOT_DIR is exported by install.sh.
source "$DOT_DIR/apps/shell/lib.sh"

# Inspect every destination before changing the first one.
check_link() {
    local src=$1 tgt=$2 replace=$3
    [ -e "$src" ] || { error "Missing link source: $src"; return 1; }
    if [ -L "$tgt" ] && [ "$(readlink "$tgt")" = "$src" ]; then return 0; fi
    if [[ $replace == 1 && ( -e $tgt.bk || -L $tgt.bk ) ]]; then
        error "Backup exists. Review $tgt.bk before installing $tgt"
        return 1
    fi
    [[ -e $tgt || -L $tgt ]] || return 0
    [[ $replace == 1 ]] || { error "Refusing to replace $tgt"; return 1; }
    confirm_default_no "Move $tgt to $tgt.bk and replace it with a link to $src?" ||
        { warn "Keeping $tgt"; return 1; }
}

# A failed link must leave the previous configuration usable.
link_config() (
    local src=$1 tgt=$2 replace=${3:-1}
    if [[ -L $tgt && $(readlink "$tgt") == "$src" ]]; then return 0; fi
    case ${4:-} in
        new) [[ ! -e $tgt && ! -L $tgt ]] || return 1 ;;
        existing) [[ -e $tgt && ! -L $tgt ]] || return 1 ;;
        link:*) [[ -L $tgt && $(readlink "$tgt") == "${4#link:}" ]] || return 1 ;;
        *) check_link "$src" "$tgt" "$replace" || return 1 ;;
    esac
    if [[ -e $tgt || -L $tgt ]]; then
        [[ $replace == 1 && ! -e $tgt.bk && ! -L $tgt.bk ]] || return 1
        trap 'if [[ ! -e $tgt && ! -L $tgt ]]; then mv -n -- "$tgt.bk" "$tgt"; fi' EXIT
        mv -n -- "$tgt" "$tgt.bk" || return 1
        [[ ! -e $tgt && ! -L $tgt ]] || return 1
    fi
    ln -sn "$src" "$tgt" || { error "Failed to link $tgt"; return 1; }
    info "linked -> $src" "$tgt"
)

source "$DOT_DIR/bootstrap.sh"

# Install PACKAGE with the first supported package manager, unless COMMAND
# (default PACKAGE) already exists: updates then need no sudo prompt.
pkg_install() {
    command_exist "${2:-$1}" && { info "already installed" "$1"; return 0; }
    info "Installing $1"
    local manager
    manager=$(package_manager) || { error "no supported package manager for $1"; return 1; }
    package_install "$manager" "$1"
}
