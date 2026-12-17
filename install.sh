#! /bin/bash

set -euo pipefail

# Resolve the repo root from this script's own location so that the installer
# works no matter what directory it is invoked from.
DOT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
DOT_LOG_LEVEL=info
source "$DOT_DIR/apps/shell/apps.sh"
source "$DOT_DIR/apps/shell/menu.sh"

usage() {
    cat <<'HELP'
Usage: install.sh                     choose apps and items from a checklist
       install.sh --profile NAME      preselect apps for this platform
       install.sh APP[:ITEM,...]...   install or update apps
       install.sh -a                  install every app
       install.sh -u                  update every installed app
       install.sh -r APP...           uninstall apps
       install.sh -p APP...           delete the data apps generated
       install.sh -l                  list apps (* = installed)

An app's ITEMS are its optional parts; a bare APP that has them opens its
checklist on a terminal, and elsewhere keeps the last choice, or the app's
defaults on a first install. `APP:` chooses none. Unticking an
app in the checklist does not uninstall it; use -r.
HELP
}

# Persist the exact menu choices. Replaying a completed app is safe if
# interrupted between recording the result and shortening the plan.
run_plan() {
    local spec completed=0 failed= remaining="$1" seen=" "
    [[ -n $remaining ]] || return 0
    while IFS= read -r spec; do
        app_check_spec "$spec" || return 1
        [[ $seen != *" ${spec%%:*} "* ]] || { error "Duplicate app: $spec"; return 1; }
        seen="$seen${spec%%:*} "
    done <<< "$remaining"
    printf '%s\n' "$remaining" | state_write "$APP_PENDING"
    while IFS= read -r spec <&4; do
        [[ -n $spec ]] || continue
        case $spec in
            *:*) app_run install "${spec%%:*}" "${spec#*:}" ;;
            *) app_run install "$spec" ;;
        esac
        if [[ $app_result == 0 ]]; then
            completed=$((completed + 1))
            remaining=$(awk -v done="$spec" '$0 != done' "$APP_PENDING")
            if [[ -n $remaining ]]; then
                printf '%s\n' "$remaining" | state_write "$APP_PENDING"
            else
                rm -- "$APP_PENDING"
            fi
        else
            failed="$failed ${spec%%:*}"
        fi
    done 4<<< "$1"
    info "Completed: $completed"
    if [[ -n $failed ]]; then warn "Pending:$failed"; fi
}

choose_apps() {
    local spec
    case ${1:-} in
        --profile) profile_menu "$2" ;;
        -m) app_menu ;;
        '') profile_menu ;;
        -a) app_names ;;
        -u) if [[ -f $APP_STATE ]]; then awk '{ print $1 }' "$APP_STATE"; fi ;;
        *)
            for spec in "$@"; do
                [[ $spec != *$'\n'* && -n $spec ]] || return 1
                if [[ $spec != *:* && -t 0 ]] && (app_load "$spec" && (( ${#items[@]} ))); then
                    app_menu "$spec" || return 1
                else
                    printf '%s\n' "$spec"
                fi
            done ;;
    esac
}

case ${1:-} in
    -h|--help) usage; exit 0 ;;
    -l) app_list; exit 0 ;;
    --profile) [[ $# == 2 ]] || { usage >&2; exit 2; } ;;
    -a|-m|-u) [[ $# == 1 ]] || { usage >&2; exit 2; } ;;
    -r|-p) [[ $# -gt 1 ]] || { usage >&2; exit 2; } ;;
    -*) usage >&2; exit 2 ;;
esac

install_lock
if [[ -L $APP_STATE || -L $APP_PENDING || -d $APP_STATE || -d $APP_PENDING ]]; then
    error "Expected regular files in ${APP_STATE%/*}"
    exit 1
fi
if [[ ${1:-} == -r || ${1:-} == -p ]]; then
    if [[ -s $APP_PENDING ]]; then
        confirm_default_no "Discard the pending plan before removing apps or data?" || exit 1
        rm -- "$APP_PENDING"
    fi
    verb=uninstall; [ "$1" = -p ] && verb=purge
    shift
    for name in "$@"; do app_run "$verb" "$name"; done
elif [[ -s $APP_PENDING && $# == 0 ]]; then
    specs=$(<"$APP_PENDING")
    printf 'Pending installation:\n%s\n' "$specs" >&2
    confirm_default_no "Resume installation?" || exit 1
    run_plan "$specs"
else
    specs=$(choose_apps "$@") || { error "Selection cancelled or unavailable"; exit 1; }
    if [[ ${1:-} == -u && -n $specs ]]; then
        available=
        while IFS= read -r name; do
            if app_check_spec "$name"; then
                available=${available:+$available$'\n'}$name
            else
                warn "Skipping unavailable recorded app: $name"
                app_failed=1
            fi
        done <<< "$specs"
        specs=$available
    fi
    [[ -n $specs ]] || exit "$app_failed"
    if [[ -s $APP_PENDING && $(<"$APP_PENDING") != "$specs" ]]; then
        confirm_default_no "Replace the pending installation plan?" || exit 1
    fi
    run_plan "$specs"
fi
exit "$app_failed"
