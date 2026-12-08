#!/bin/bash
# COLORTERM crosses SSH as LC_COLORTERM: the local shell exports it, the remote
# shell restores it, and an unknown terminal with no hint gets neither.
set -euo pipefail
cd -- "$(dirname -- "$0")/../../.."

probe() {
    local shell=$1
    shift
    env -i HOME=/nonexistent "$@" "$shell" -c \
        'set -eu; . ./apps/shell/lib.sh; printf "%s|%s\n" "${COLORTERM:-}" "${LC_COLORTERM:-}"'
}

for shell in bash zsh; do
    command -v "$shell" > /dev/null || continue
    # Local: a known truecolor terminal is detected and exported for SSH.
    [ "$(probe "$shell" TERM=alacritty)" = 'truecolor|truecolor' ]
    # Remote: a generic TERM is restored from what the client sent.
    [ "$(probe "$shell" TERM=xterm-256color LC_COLORTERM=truecolor)" = 'truecolor|truecolor' ]
    # An existing COLORTERM wins over the forwarded one.
    [ "$(probe "$shell" TERM=xterm-256color COLORTERM=24bit LC_COLORTERM=truecolor)" = '24bit|24bit' ]
    # Unknown terminal without a hint: nothing is guessed.
    [ "$(probe "$shell" TERM=xterm-256color)" = '|' ]
done
printf 'COLORTERM forwarding passed\n'
