#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")/../../.."
source apps/mise/app.sh

# Stub host commands so the test never touches installed packages.
command_exist() { [ "$1" = "${manager:-}" ]; }
ldconfig() { printf '%s\n' "${cache:-}"; }
pkg_install() { printf '%s\n' "$1"; }
info() { :; }
warn() { printf '%s\n' "$*" >&2; }

OSTYPE=linux-gnu
present=$'\tlibatomic.so.1 (libc6,x86-64) => /lib64/libatomic.so.1'
cache=$present
[ -z "$(node_libatomic)" ]
cache=$'\tlibc.so.6 (libc6,x86-64) => /lib64/libc.so.6'
manager=apt-get
[ "$(node_libatomic)" = libatomic1 ]
manager=dnf
[ "$(node_libatomic)" = libatomic ]
pkg_install() { return 1; }
[ -z "$(node_libatomic 2>/dev/null)" ]

OSTYPE=darwin24
cache=
[ -z "$(node_libatomic)" ]
echo 'Node libatomic installation passed'
