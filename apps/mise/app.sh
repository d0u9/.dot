desc="mise binary and global language runtimes (shims on PATH)"
release=(mise)
link_replace=0
link=("conf.toml:$HOME/.config/mise/conf.d/00-dot.toml")
items=(node:on python go:on)

# Run from $HOME: mise also reads the config of every directory above the
# working directory, which could shadow the global one being changed.
item_install() {
    local spec=$1@latest
    if [ "$1" = node ]; then
        spec=node@lts
        node_libatomic
    fi
    (cd -- "$HOME" && mise use -g "$spec")
}

# Official Linux Node builds link libatomic.so.1, which minimal installs omit.
# The cache is read whole: `ldconfig -p | grep -q` fails under pipefail.
node_libatomic() {
    case $OSTYPE in linux*) ;; *) return 0 ;; esac
    case $(PATH=$PATH:/sbin:/usr/sbin ldconfig -p 2>/dev/null) in
        *'libatomic.so.1 '*) info "already installed" libatomic; return 0 ;;
    esac
    local package=libatomic
    command_exist apt-get && package=libatomic1
    pkg_install "$package" || warn "continuing without $package; node may fail to start"
}
item_uninstall() { (cd -- "$HOME" && mise unuse -g "$1"); }
