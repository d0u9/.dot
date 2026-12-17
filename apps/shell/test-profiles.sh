#!/bin/bash
set -euo pipefail
DOT_DIR=$(cd "$(dirname "$0")/../.." && pwd)
source "$DOT_DIR/apps/shell/apps.sh"
source "$DOT_DIR/apps/shell/menu.sh"

# Inspect the initial selection before the checklist opens its terminal.
APP_STATE=/dev/null
app_recorded() { [[ $1 == "${recorded:-}" ]]; }
definition=$(declare -f app_menu)
inspect_selection() {
    for ((i=0; i<n; i++)); do
        [[ ${on[i]} == 1 ]] || continue
        if [[ ${parents[i]} == - ]] || [[ ${on[parents[i]]} == 1 ]]; then
            echo "${ids[i]}"
        fi
    done
    exit 0
}
eval "${definition/exec 3<> \/dev\/tty/inspect_selection}"
OSTYPE=linux-gnu
[[ $(profile_menu linux-minimal) == $'bash\ncli' ]]
[[ $(profile_menu linux-server) == $'age\nbash\ncli\neza\njq\nmise\nzellij' ]]
recorded=jq
[[ $(profile_menu linux-minimal) == $'bash\ncli\njq' ]]
unset recorded
if profile_menu ../linux-minimal 2>/dev/null; then exit 1; fi
if profile_menu linux-unknown 2>/dev/null; then exit 1; fi
OSTYPE=darwin
if profile_menu linux-server 2>/dev/null; then exit 1; fi

# No external tools, package installation or checkout needed for either flag.
for flag in -h --help; do
    help=$(PATH=/nonexistent /bin/bash "$DOT_DIR/bootstrap.sh" "$flag")
    [[ $help == "$(PATH=/nonexistent /bin/bash -s -- "$flag" < "$DOT_DIR/bootstrap.sh")" ]]
    [[ $help == *linux-minimal* && $help == *linux-server* && $help == *mise:* ]]
    [[ $help == *--profile* && $help == *' -m '* && $help == *' -l '* ]]
done
echo 'Profile checks passed'
