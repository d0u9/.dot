#!/bin/bash

# Shared installer helpers. $DOT_DIR is exported by install.sh.
source "$DOT_DIR/apps/shell/lib.sh"

# QUESTION [DEFAULT]: without a terminal, answer DEFAULT (y unless n).
yes_or_no() {
    if [ ! -t 0 ]; then [ "${2:-y}" = y ]; return; fi
    while true; do
        read -p "$1 ([y]/n)?" -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]] || [ -z "$REPLY" ]; then
            return 0
        elif [[ $REPLY =~ ^[Nn]$ ]]; then
            return 1
        else
            echo "Please entry Y, y or N, n"
        fi
    done
}

back_or_override() {
    local file="$1"
    if [ -L "$file" ]; then
        rm -f "$file"
        return 0
    fi
    [ -e "$file" ] || return 0
    if ! yes_or_no "$file exists, back it up"; then
        rm -fr "$file"
        return 0
    fi
    if [ -e "$file.bk" ]; then
        if ! yes_or_no "$file.bk exists, override it" n; then
            error "Can't backup $file, skipped"
            return 1
        fi
        rm -fr "$file.bk"
    fi
    mv "$file" "$file.bk"
}

# SRC DEST [REPLACE=1]: 0 permits only a new or already identical link.
link_config() {
    local src="$1"
    local tgt="$2"
    local flags=-sfn
    if [ ! -e "$src" ]; then
        error "link source does not exist: $src"
        return 1
    fi
    if [ -L "$tgt" ] && [ "$(readlink "$tgt")" = "$src" ]; then
        info "already linked" "$tgt"
        return 0
    fi
    if [ "${3:-1}" = 0 ]; then
        if [ -e "$tgt" ] || [ -L "$tgt" ]; then
            error "link destination exists; refusing to replace it" "$tgt"
            return 1
        fi
        flags=-s
    else
        back_or_override "$tgt" || return 1
    fi
    if ! ln "$flags" "$src" "$tgt"; then
        error "failed to link $tgt -> $src"
        return 1
    fi
    info "linked -> $src" "$tgt"
}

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
