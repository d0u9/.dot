# Working in .dot

## Repository boundaries

`.dot` owns the public application configuration and its installers. `conf/`
is an ignored, independent Git repository containing private configuration.
It can be read and modified when relevant to the task; read `conf/AGENTS.md`
before working there. From this root, use `git -C conf status`,
`git -C conf diff`, and other `git -C conf ...` commands for its changes.
Parent Git operations do not include that repository. Keep reviews and any
requested commits separate, and never force-add `conf/` to the public repo.

`skills/` and `private/` are other local independent repositories. The parent also ignores
`conf_pub/`, `conf_host/`, `conf_cloud_cn/`, `conf_cloud_global/`, and `scripts`;
ignore entries do not prove those directories exist. Resolve ownership before
working in them. Do not search all nested repositories or downloaded plugins
when a task only concerns the public configuration. Start with `git ls-files`
or a scoped `rg` search.

## Public repository: no private data

This repository is PUBLIC: anyone can access, clone, search, and archive it.
Privacy is a hard requirement for every change, including this AGENTS.md.
Never put any private data in this repository, even temporarily or in an
uncommitted file. Nothing in it may identify a real deployment,
person or network: not in code, comments, help text, error messages, tests,
fixtures, testdata, documentation, examples, generated files or commit
messages. History counts: a value committed once has leaked, even if a later
commit removes it.

- Use only reserved or obviously invented values: domains under
  `example.com`, `example.net`, `example.org` or `.test`; addresses from
  `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24` and `2001:db8::/32`,
  and private ranges only in plainly made-up forms such as `10.0.0.0/24`;
  MAC addresses starting `02:00:00`; names such as `alice`, `bob`,
  `host-a`, `node-1`.
- Never copy a value from a real configuration into this repository, even
  to reproduce a bug. Reduce the case to invented values first.
- Never add a script, definition or default that only serves one particular
  deployment. Add the generic capability here; the deployment-specific part
  stays in that deployment's own private configuration.
- `conf/`, `private/` and the other ignored nested repositories are private.
  Nothing from them may be copied into the public tree: not a host name, a
  path layout, an address, nor a hook that names them.
- Private data includes credentials, tokens, API keys, passwords, cookies,
  private keys, connection strings, personal or employer information, email
  addresses, account identifiers, internal domains, hostnames, IP/MAC addresses,
  private remote URLs, machine-specific paths, logs, history, and screenshots containing
  any of them. Renaming a variable or partially masking a value does not make
  real data suitable for this public repository.
- Read only the private files needed for the authorized task. Do not dump
  private configuration, environment variables, credentials, history, or
  private Git remotes into tool output, chat, reports, PR descriptions, or
  external services. Describe findings with invented examples and minimal,
  sanitized excerpts; do not upload private content for debugging.
- Ignored does not mean safe to publish. Verify ignore coverage before creating
  a host hook or generated file, and check the actual staged diff before any
  requested commit. Review filenames, symlink targets, and generated artifacts
  as well as file contents. Never stage nested private repositories or use
  force-add to bypass their exclusion.
- If a change seems to need real data, keep that data in its private repository
  and implement only generic behavior here. If that boundary cannot be kept,
  stop and ask the maintainer; do not publish the value to explain the problem.
- If private data is found in public files or history, do not repeat it in
  output, commit, push, or rewrite history. Report the affected location without
  the value and ask the maintainer to coordinate removal and, for credentials,
  revocation. Deleting the current file does not undo a historical leak.
- Do not bypass commit hooks (`--no-verify`) that check for private data,
  and do not reword a rejected value to slip past them.

## Layout and installation

```text
.dot/
├── bootstrap.sh              new-host setup: clone or update, then install.sh
├── install.sh                public installer dispatcher
├── apps/
│   ├── <app>/app.sh          per-application declarations
│   ├── shell/                shared Bash/Zsh runtime and installer helpers
│   │   ├── apps.sh              app engine: install, uninstall, state
│   │   ├── menu.sh              the install.sh -m checklist
│   │   ├── fallbacks            command replacement candidates, both shells
│   │   ├── go.sh                shared Go workspace and binary paths
│   │   └── release.sh           official prebuilt release installer, Bash only
│   ├── release/             release recipes and the dgspkg command
│   ├── cli/                 rg, fd, 7zz and tree-sitter, no configuration
│   ├── mise/                mise and its global runtimes (node, python, go)
│   ├── ssh/                 OpenSSH configuration source
│   ├── sshc/                removable OpenSSH client defaults
│   ├── zsh/                 core shell, prompt, plugins, and integrations
│   │   ├── bin/zsh-compile      byte-compilation command, not on $PATH
│   │   ├── lib/compile.zsh      shared compilation targets and routine
│   │   ├── lib/toolcache.zsh    shared cache for tool-generated shell init
│   │   └── doc/completion.md    proposed completion registry (not implemented)
│   ├── bash/                lightweight server shell, completion, and prompt
│   ├── nvim/                Lua/Vim config and plugin specs
│   ├── alacritty/           TOML config and downloaded themes
│   └── zellij/              KDL overrides of upstream defaults
├── conf/                   independent private configuration repository
├── skills/                 independent agent skills repository
├── private/                separate private repository
```

`install.sh` resolves its location into `DOT_DIR` and drives
`apps/shell/apps.sh`. Every directory with an `app.sh` is an app; that file
only declares what the app owns -- `desc`, `release` (dgspkg tools), `git`
checkouts, `link` pairs, optional `items` with `item_install` and
`item_uninstall`, `data` paths it generates -- plus an optional `post` function, run last with `APP_DIR`
set. `default_on=0` leaves an app unchecked in a new-host checklist; explicitly
requested and recorded installed apps still start checked. The engine performs the declarations, so installing again is updating,
and uninstalling reverses them: links are removed and their `.bk` backups
restored, checkouts deleted, and release tools removed unless another
installed app declares them. Installed apps and their chosen items are
recorded in `${XDG_STATE_HOME:-~/.local/state}/dot/apps` after success.
`install.sh` tracks remaining specs in `pending` beside it. The installer and
release commands share `bootstrap.sh`'s `install.lock`. Fresh clones use private
`.dot-tmp/bootstrap/` staging under the target parent. Recovery and exclusion
are tested in `apps/shell/test-resume.sh`. Usage:
`install.sh APP[:ITEM,...]`, no argument or `-m` checklist, `-a` all, `-u` update installed,
`-r APP` uninstall, `-p APP` delete its `data` (uninstall never does),
`-l` list. Each app runs in a subshell with errexit;
a failure is reported and the run continues. Without a terminal, configuration replacement is declined.
The `install_profiles` registry in `bootstrap.sh` supplies offline help and checklist defaults.
`apps/shell/test-profiles.sh` checks profile selection and recorded apps.
Add an app by adding `apps/NAME/app.sh`, not by extending the engine.

Current installation targets (link location → repository source):

| Application | Link location | Source |
| --- | --- | --- |
| Bash | `~/.bashrc`, `~/.bash_profile` | `apps/bash/bashrc`, `apps/bash/bash_profile` |
| Zsh | `~/.zshrc` | `apps/zsh/zshrc` |
| Neovim | `~/.config/nvim` | `apps/nvim/` |
| Alacritty | `~/.config/alacritty` | `apps/alacritty/` |
| Zellij | `~/.config/zellij` | `apps/zellij/` |
| mise settings | `~/.config/mise/conf.d/00-dot.toml` | `apps/mise/conf.toml` |
| SSH client defaults | `~/.ssh/config.d/00-dot.conf` | `apps/ssh/config` |
| Releases | `~/.local/bin/<tool>` → `~/.local/lib/<tool>/current` | `release=` in each `app.sh`, `apps/release/recipes/` |

The current installers use `$HOME/.config` explicitly, not `$XDG_CONFIG_HOME`.
Do not claim XDG support without tracing these consumers.

Checkout location is not assumed. `install.sh` resolves `DOT_DIR` from its own
path, and `apps/zsh/zshrc` derives the same value from the location of the file
being sourced (`${${(%):-%x}:A:h:h:h}`, which resolves the `~/.zshrc` symlink),
then defines `DOT_ZSH_DIR` and `DOT_CONF_DIR` from it. Public and private shell
files locate everything through those three variables; `bin/zsh-compile`
resolves its own path the same way. Do not reintroduce a literal `~/.dot`, and
do not add a `~/.dot` fallback for them -- guessing would silently act on the
wrong tree on a host that keeps the checkout elsewhere.
Symlinked source edits can take effect on the next application launch or
reload. Inspect links before editing an installed path. A folder being present
in `apps/` does not mean that app is installed on this host.

App installers use Bash with `set -euo pipefail` and share `apps/shell/install.sh`.
Use its `link_config` helper for new links. Identical links are a no-op. Replacing any other
link, file or directory requires explicit confirmation and a free `.bk` path.
`apps/shell/test-links.sh` checks these safeguards. An app can declare `link_replace=0` to refuse occupied destinations
unless they are already its own identical links; this also disables restoring
`.bk` files on uninstall. Use this for removable layers such as SSH so foreign
files and links are never displaced. Installers can also download themes, clone/update plugins, and
bootstrap editor tooling. They are not read-only validation commands.

### Removable configuration for externally managed applications

For applications installed and managed outside this repository, such as the
system SSH client, add configuration as a removable layer. The layer may
override existing settings while enabled, but deleting only the files or
links we add must restore the previous configuration behavior on the next
load, without restoring backups or running a cleanup script.

Prefer the application's native drop-in or `Include` mechanism. Do not replace
its existing system or user configuration files. If an existing entry file
needs an include, keep that edit minimal and ensure it remains harmless when
our files are absent. Scope installation and uninstallation to our additions;
leave unrelated configuration, keys and application state alone. Verify both
override behavior while enabled and fallback behavior after removal.

Applications whose installation and configuration this repository manages,
such as Neovim, may continue to use the existing whole-file or directory
symlink approach. This rule does not require migrating those apps.

`DEPENDENCIES.md` is the canonical new-host dependency inventory. Whenever a
change introduces, removes, renames, or materially changes the use of an
external executable, application, font, language toolchain, build tool, or
package-manager package, update that document in the same change. Keep each
entry in the correct required, strongly recommended, optional, or
repository-managed category, and cover macOS/Linux differences when relevant.

The Zsh app installs fzf and zoxide through dgspkg. A release that fails is
reported and the configuration is still linked. `pkg_install` in
`apps/shell/install.sh` is the app entry point for system packages. It sources
the shared manager selection, installation and privilege helpers from
`bootstrap.sh` so they also work before clone
(Homebrew without sudo, apt, dnf, microdnf, pacman or apk with root privileges).
The standalone prerequisite list lives there for the same reason.
`apps/shell/test-packages.sh` checks package selection and command dispatch.
The Bash app uses `pkg_install` for bash-completion and only warns when it fails.

mise is used through its shims, not `mise activate`: both shells prepend
`${MISE_DATA_DIR:-${XDG_DATA_HOME:-~/.local/share}/mise}/shims` to `PATH`
when it exists, so there is no prompt or directory-change hook.

## Tracked configuration versus generated state

This repository is shared between machines, so the dividing line is what a
different machine could not reproduce for itself:

- Tracked: hand-written configuration and pinned versions. Everything under
  `apps/zsh/` and `apps/bash/` except host-conf contents (only each directory's
  `note.txt` usage note is tracked) and generated
  `.zwc` files, the Neovim
  configuration, the Alacritty/Zellij sources, the
  installers, and the documentation.
- Generated inside the repository, ignored: `apps/nvim/runtime/*` (plugins, the lazy.nvim lockfile,
  Mason, parsers, undo/backup/swap), downloaded Alacritty
  themes under `apps/alacritty/plugins/*`, and compiled `.zwc` files beside
  public shell sources. Tracked README files in these directories are exceptions.
- Private inside the repository, ignored: all contents of
  `apps/zsh/host-conf/` and `apps/bash/host-conf/`, except each directory's public
  `note.txt` usage note. This includes dotfiles and subdirectories, regardless of
  extension. Host hooks may be hand-written private configuration or symlinks,
  not reproducible build output. `note.txt` also preserves the directory in Git;
  do not add a separate placeholder. Never store private data in this tracked
  note; use only generic instructions and invented examples.
- Generated outside the repository, per host: the Zsh plugin checkouts under
  `${XDG_DATA_HOME:-~/.local/share}/zsh/plugins` and the `.zwc` files compiled
  beside them; `${XDG_CACHE_HOME:-~/.cache}/zsh/` (`zcompdump-*` and its
  `.zwc`, `zcompcache/`, `gitstatus-probe`, `brew-shellenv.zsh`,
  `dircolors.zsh`, `fzf-init.zsh`, `zoxide-init.zsh`, and a
  `zcompdump-*.lock` directory plus `zcompdump-*.new.<pid>` files while a
  background dump rebuild is in flight); Powerlevel10k's `p10k-*` caches and `~/.cache/gitstatus`;
  and the history file.

The rule that decides where regeneration belongs: the installer is for things
that must be fetched over the network -- plugin checkouts, downloaded themes,
packaged tools. Anything derived from what is already on the machine is
generated on demand by the shell that needs it, and is valid again after being
deleted, after an OS upgrade, or on a machine that has never run the installer.
Every cache listed above is rebuilt this way, including the plugins' `.zwc`,
which `core/plugins.zsh` refreshes when a compiled file is missing or older
than its source and `zsh-compile` rebuilds on request. Do not move any of them
into the installer, and do not commit generated output to make another machine
skip the work: a `.zwc` is tied to the Zsh version that wrote it, and a
completion dump to the host's `fpath`.

`~/.local` is the account's install prefix: what this user installed without
root and outside any package manager. `core/shell.zsh` puts `~/.local/bin` on
`$PATH`; `~/.local/lib` holds unpacked toolchains and SDKs, and
`~/.local/share/man` their manual pages. Bash adds that manual directory when
present and adds `~/.local/lib` to `LD_LIBRARY_PATH` on Linux when present.
`~/.local` is the default destination for many account-local installers. Its content is
per-architecture, machine-local, and belongs to the generated category above:
never committed, and reproduced by fetching, not by copying between hosts.
`apps/shell/go.sh` is sourced by both shells and exports
`GOPATH=${XDG_DATA_HOME:-$HOME/.local/share}/go` and `GOBIN=$HOME/.local/bin`.
This sets destinations for Go workspace data and `go install` binaries; it
neither installs nor selects a Go toolchain. A binary placed in the prefix by
hand still needs a recorded provenance and update path.

`apps/release/dgspkg` is that path for official prebuilt binaries; it is not
on `$PATH`, and both shells reach it through the `dgspkg` function in
`apps/shell/lib.sh` (Bash sets `DOT_DIR` for it). Apps name the tools they
need in `release=`, and `apps/release/recipes/NAME.sh` says where each tool's release lives: the
GitHub repository, the asset name for `macos`/`linux` and `arm64`/`x86_64`,
and the executable inside the archive. Recipes with multiple commands declare
`release_links=(COMMAND:BIN ...)`;
all commands share the same version, upgrade and uninstall operation.
`release_format=binary` marks a single uncompressed executable instead of an archive.
Each version is unpacked whole into `~/.local/lib/NAME/VERSION/`,
`~/.local/lib/NAME/current` points at it, and
`~/.local/bin/NAME` links through `current`. Manual pages the archive keeps
in any `manN` directory are linked through `current` into
`~/.local/share/man/manN/`, replaced on each install and removed on
uninstall. Installing keeps the previous
version for a download-free switch back and removes older ones. A VERSION may
be a channel (`latest`, `stable`, or what the recipe adds, such as nvim's
`nightly`); channels resolve to a concrete version before anything is
compared or named, so a channel upgrades when it moves and a moving tag never
names a directory. The last request is saved in `~/.local/lib/NAME/channel`
and is the default for later installs; `dgspkg upgrade` without NAME
upgrades every installed tool along its channel. Downloads are checked against the sha256 GitHub records
for the asset, with a warning when none is published. The scope is macOS and
Linux tools with official prebuilt binaries; a tool without one stays with
the platform package manager. Shared logic lives in `apps/shell/release.sh`;
add a tool with a recipe, not with download code in an installer.

`core/p10k.zsh` is tracked and hand-edited, but it is also what
`POWERLEVEL9K_CONFIG_FILE` points at, so running `p10k configure` overwrites a
tracked file and discards the hand-written customizations. Edit it
directly instead.

## Shell priority

Zsh is the daily interactive shell on the workstation; Bash is the minimal
configuration on servers. When the two conflict, Zsh wins, and Zsh startup
latency and responsiveness are the binding constraint.

Two consequences for shared code:

- Never make Zsh pay for Bash. Do not lower a Zsh implementation into a
  Bash/Zsh common subset when that costs startup time or gives up a native
  mechanism: `(( $+commands[x] ))` is a builtin table lookup while
  `$(command -v x)` forks a subshell, and associative arrays, `emulate -L zsh`
  and glob qualifiers have no portable equivalent. Shared runtime helpers in
  `apps/shell/` are written in the common subset because both shells source
  them; that is a property of those files, not a target for the Zsh core.
- Bash may lag. Reduced functionality, duplicated logic and a missing cache are
  acceptable on the Bash side. Where a policy table has to exist in both
  shells, keep both copies readable and detect divergence with a check rather
  than eliminating the duplication by moving the decision into Bash-compatible
  code.

These pairs look alike on purpose; do not merge them. Add a pair here, with its
reason, when a change creates another one:

| Pair | Why it stays apart |
| --- | --- |
| `apps/zsh/core/aliases.zsh`, `apps/bash/aliases.bash` | Zsh uses its command table and associative arrays; Bash must run on macOS's 3.2. The candidates themselves are shared through `apps/shell/fallbacks`. |
| `apps/zsh/lib/host-hooks.zsh`, `_dot_source_host_hooks` in `apps/bash/bashrc` | Zsh uses glob qualifiers and also accepts `.zsh` hooks. |
| `apps/zsh/core/integrations.zsh`, `apps/bash/integrations.bash` | Zsh caches generated init scripts and defers zoxide's hook; Bash evaluates them directly. |

Historical reference measurements on macOS (Darwin 24.6, Apple Silicon),
for judging whether an optimization is worth investigating. The measured
configuration started in about 310ms; these are not current-host guarantees:

| Segment | Cost |
| --- | --- |
| `compinit` building the dump from cold | 1220ms |
| `compinit` full run, dump still valid | 78ms |
| `compinit -C` (cached dump) | 47ms |
| Powerlevel10k | 48ms |
| `mise activate zsh` | 35ms |
| `fzf --zsh` | 16.5ms |
| `zoxide init zsh` | 9ms |
| `gdircolors -b` | 9ms |
| `zsh -f` empty shell | 12.4ms |
| plain fork | 6ms |

The daily-driver cost is what survives the caches: the `fzf`, `zoxide` and
`dircolors` rows are paid once per cache generation, not per shell, and
instant prompt hides most of the remainder from the person typing. The `mise`
row describes the measured configuration, not a public startup integration.
Measure the relevant current configuration before claiming a performance gain.

Restructuring the shared helpers does not show up in that budget. Measured
on macOS 26.6 (Apple Silicon) with `zsh -f`, sourcing the byte-compiled
1752-line `apps/shell/lib.sh` costs about 0.075ms -- roughly 0.02% of the
startup above -- against about 2.2ms when it is not compiled. Compilation is
what matters; splitting those helpers per platform, or moving them to
`autoload`, buys nothing measurable. Decide their structure on readability,
and do not describe such a change as a startup optimization.

## Module scope and dependencies

A file serves one concern, however short its functions are. When unrelated
changes keep landing in the same file, split it by concern. Function length is
a signal, not the goal: split a long function along the steps of its work.
`apps/shell/lib.sh` predates this rule and mixes logging, path, link, network,
Docker, Git and archive helpers. Do not take it as a model; propose a split
before adding another unrelated concern to it.

Sourcing goes only to a lower layer, and two files never source each other,
directly or through others. What both need moves into a file below them. From
the bottom up:

- Installer: `apps/shell/lib.sh` and `bootstrap.sh` → `apps/shell/install.sh` →
  `apps/shell/release.sh` → `apps/shell/apps.sh` → `apps/shell/menu.sh` →
  `install.sh`. `apps/release/dgspkg` is a second entry point on `release.sh`.
  `menu.sh` uses functions from `apps.sh` but leaves sourcing it to the caller;
  `bootstrap.sh` likewise expects `error` and `command_exist` from whoever
  sources it, and defines its own when run standalone.
- Shells: `apps/shell/{lib,go}.sh` and `apps/zsh/lib/` → `apps/zsh/core/` →
  `apps/zsh/{pre,post}.zsh` → `apps/zsh/zshrc`. Within `core/`, `shell.zsh`
  sources `homebrew.zsh` and `p10k.zsh` sources `prompt-options.zsh`, never the
  reverse. `apps/zsh/bin/zsh-compile` is a second entry point on `lib/`. Bash
  has `apps/bash/*.bash` on top of `apps/shell/{lib,go}.sh`, loaded by
  `apps/bash/bashrc`.

`apps/*/app.sh`, `apps/release/recipes/*.sh` and host hooks are not layers. They
are declarations and extension points: a mechanism finds them by path and
sources them, never by naming a particular one, and they may use its helpers.

An entry point may load or start what it needs. Two upward calls are
deliberate, and both start a process instead of sourcing a file. `bootstrap.sh`
runs `install.sh` last, because it has to work before the clone exists. The
`dgspkg` function in `lib.sh` runs `apps/release/dgspkg`, which keeps the
installer out of interactive shells. Name any other exception here with its
reason.

## Shell loading and configuration placement

The effective order starting at `apps/zsh/zshrc` is:

```text
base variables → core/prompt-options.zsh → instant prompt → lib.sh → go.sh
  → pre.zsh → readable host-conf/*-pre.{sh,zsh} hooks in lexical order
  → optional hook-trace start warning
  → core/shell.zsh for options, $PATH, completion and key bindings
  → post.zsh
      → core/prompt.zsh → Powerlevel10k with core/p10k.zsh
      → core/git-autofetch.zsh for background upstream fetch
      → core/aliases.zsh for optional GNU replacements and shortcuts
      → core/integrations.zsh for fzf and zoxide
      → core/plugins.zsh: byte-compile, then autosuggestions, then syntax
        highlighting last
      → optional hook-trace completion warning
      → readable host-conf/*-post.{sh,zsh} hooks in lexical order
```

Set `DOT_ZSH_TRACE_HOOKS=1` for a diagnostic shell that prints the pre/post
boundary warnings. This deliberately skips Powerlevel10k instant prompt for
that shell so the diagnostic output does not trigger its console-I/O warning.

Choose scope first, then execution phase:

| Scope | Placement |
| --- | --- |
| Pre/post extension points | `apps/zsh/{pre,post}.zsh` |
| Optional per-host pre/post hooks | `apps/zsh/host-conf/*-{pre,post}.{sh,zsh}` |
| Optional per-host Bash hooks | `apps/bash/host-conf/*-{pre,post}.sh` |
| Portable public shell behavior | `apps/zsh/core/shell.zsh` |
| Interactive aliases and GNU replacements | `apps/zsh/core/aliases.zsh` |
| Background Git upstream fetch | `apps/zsh/core/git-autofetch.zsh` |
| Shared Go environment | `apps/shell/go.sh` |
| Host-hook selection and ordering | `apps/zsh/lib/host-hooks.zsh` |
| Interactive tool integration | `apps/zsh/core/integrations.zsh` |
| ZLE plugins and load order | `apps/zsh/core/plugins.zsh` |
| Logic shared by startup and commands | `apps/zsh/lib/*.zsh` |
| A repository command, run by full path | `apps/zsh/bin/*` |
| Early and post-reset prompt policy | `apps/zsh/core/prompt-options.zsh` |
| Prompt loading and backend policy | `apps/zsh/core/prompt.zsh` |
| Powerlevel10k settings | `apps/zsh/core/p10k.zsh` |
| Personal, OS, host, employer, or project configuration | Private repository governed by its own instructions; expose through ignored host hooks |
| Initialization requiring final hook ownership | End of executable setup in `apps/zsh/zshrc` |

Private Zsh files remain in `conf/`, but that directory is not scanned or
sourced directly by the public startup path. `host-conf/` loads every readable
regular file or symlink whose name ends in `-pre.sh` or `-pre.zsh` before
`core/shell.zsh`, and every `-post.sh` or `-post.zsh` hook after syntax
highlighting. Prefixes do not enable or select a hook; they only determine the
lexical order within each phase. Other suffixes are ignored. A hook may be an
ignored symlink into `conf/`; verify the link target and readability before
describing it as active. Names such as "shared" or "public" inside a private
repository do not establish that its contents are safe to publish.

Powerlevel10k loads first in `post.zsh`, followed by Git autofetch, aliases,
fzf and zoxide, then autosuggestions and syntax highlighting. Syntax highlighting must remain last
so it sees the final ZLE widget set. Before sourcing them, `core/plugins.zsh`
byte-compiles anything out of date, using `lib/compile.zsh`. Its targets are
the plugin files this configuration sources and the configuration's own files;
Powerlevel10k compiles itself, `zshrc` is opened as `~/.zshrc` so its `.zwc`
would land outside the repository, and the highlighter test data no shell
reads is excluded. That check costs about 2.6ms and saves about 15ms. A `.zwc`
older than its source is ignored by Zsh, so a missed recompilation is slower,
never stale, and a plugin directory that is not writable simply goes
uncompiled.

`bin/zsh-compile` performs the same work explicitly -- `zsh-compile` for what
is out of date, `force` for everything, `clean` to remove the compiled files,
`prune` for orphans, `list` to show their state -- and the installer calls it
after updating the plugin checkouts. Zsh sources a `.zwc` even when its source
file is gone, and `.zwc` files are untracked, so git never removes one: after
deleting or renaming a configuration file, or checking out a commit that
predates it, the shell keeps running the old file until `prune` removes it. Nothing in this repository is put on `$PATH`; run it as
`$DOT_ZSH_DIR/bin/zsh-compile`. All three paths share `lib/compile.zsh`, so the target list
cannot drift between them; add a target there, not in a caller. The prompt uses an installed gitstatusd
only when its version satisfies Powerlevel10k's own platform metadata;
otherwise it uses Zsh's `vcs_info` fallback and never downloads a binary during
startup. That compatibility answer is cached under `$XDG_CACHE_HOME/zsh` and
keyed on the sizes and modification times of Powerlevel10k's gitstatus
installer and of the daemon it resolved, so the probe forks only after one of
them changes. Fallback shells keep instant prompt and instead delete an instant
prompt cache that still carries a `_p9k_preinit` function, which is the only
part of that cache able to start a daemon this host has rejected. The readable
post host hook runs only after this core setup has completed.

`core/git-autofetch.zsh` registers a `precmd` hook that fetches the current
branch's upstream remote in a disowned background job, throttled per worktree
using `FETCH_HEAD` modification time. `DOT_GIT_AUTOFETCH_INTERVAL` defaults to
300 seconds; set it to `0` to disable. It skips detached HEADs and branches
without an upstream remote, disables terminal credential prompts, and defaults
SSH to batch mode unless `GIT_SSH_COMMAND` is already set. This is network
activity at prompt time: isolated checks should use `zsh -f`, avoid private
hooks, and disable autofetch if loading the full configuration is necessary.

Prefer Zsh's native autoload mechanism for command-specific completion and add
other integrations individually only when needed. `apps/zsh/doc/completion.md`
is a design proposal for a completion registry and refresh command; it is not
implemented, so do not describe any part of it as current behavior.

The fzf integration prefers `fzf --zsh` and falls back to package-provided
`completion.zsh` and `key-bindings.zsh` files for older releases. Zoxide loads
after `compinit` and explicitly owns the `z` and `zi` commands. Both init
scripts, GNU `dircolors` output and `brew shellenv zsh` go through
`lib/toolcache.zsh`, which caches them as generated files under
`$XDG_CACHE_HOME/zsh` and re-sources them from there, so startup forks none of
the four. Each cache's first line records
the generating command and a fingerprint of the resolved executable -- path,
size and modification time -- and is regenerated when either changes. Do not
replace that with a timestamp comparison against the cache: a Homebrew install
is a symlink into `Cellar/<version>/`, test operators follow it, and the
bottle's build time is normally older than the cache it would need to
invalidate. Zoxide's `chpwd` hook is copied
and replaced by one that runs the original in a disowned background job:
`zoxide add` takes about 29ms to start against 3.5ms for a plain fork, and
paying that between Enter and the next prompt made every `cd` visibly slower
(about 85ms against 31ms for two `cd`s). The database is written a moment
after the `cd` instead of during it. Aliases created
by `core/aliases.zsh` are tracked so re-sourcing it removes stale managed
aliases before applying the current table.

The completion dump is never rebuilt in the foreground once it exists.
`core/shell.zsh` runs `compinit -C`, which skips both the security check and
the staleness comparison, and a dump older than a day is replaced by a
detached `zsh -f` for the *next* shell to load. Measured with zprof, that
takes `compinit` from 46-48ms plus a 10ms `compaudit` down to a steady 26ms on
the shell that finds an expired dump. A dump that does not exist yet is still
built in the foreground: that shell would otherwise have no completions.

Nothing is lost against the earlier full run every 24 hours, which also served
a dump up to a day old. A completion installed a moment ago appears once the
dump is rebuilt; delete the dump and start a shell to force it now.

Three details in that rebuild are load-bearing. `$fpath` is passed to the
background shell explicitly, because a `zsh -f` starts with the default
`$fpath` and would write a dump missing every completion reached through
Homebrew or this account's `site-functions` -- a shell loading it later would
silently lose those completions rather than fail. The lock is a directory, so
`mkdir` is atomic and a burst of shells starting together produces one
rebuild; a lock left by a killed rebuild is taken over after an hour, without
which the dump would never refresh again. And the dump is moved into place
before its compiled form: a shell starting inside that window sees a `.zwc`
older than the dump, ignores it and reads the dump, costing one slower
startup, where the other order would hand it a `.zwc` whose content does not
match the dump beside it.

### Bash loading

`apps/bash/bashrc` resolves `DOT_BASH_DIR`, sources `apps/shell/lib.sh` and
`apps/shell/go.sh`, sets `PATH` and history, then runs readable `host-conf/*-pre.sh` hooks in lexical
order, followed by `aliases.bash`, `completion.bash`, `integrations.bash`,
`prompt.bash`, and finally readable `host-conf/*-post.sh` hooks. Other
suffixes are ignored. Host hooks are the place for per-host Bash settings;
for example, a pre hook can set `DOT_PROMPT_HOST` to replace `\h` after `@`
in the prompt without renaming the machine. `prompt.bash` escapes that value
like a branch name, so it cannot inject prompt syntax.

### Optional tool initialization and explicit fallback lists

Before running any tool-generated initialization such as
`eval "$(xxx init zsh)"`, check that the executable exists with
`(( $+commands[xxx] ))`. This applies to cached initialization too: never
source a stale init script for a missing tool. Keep the check visible at the
integration call site, and retain the shared guard in `lib/toolcache.zsh`.
Also verify the resolved path is executable: Zsh's command hash can survive
an uninstall. An absolute path may be passed instead of a command name, for
an executable that is not on `$PATH` yet -- `core/homebrew.zsh` runs before
`brew shellenv` has added its prefix -- and the guard then tests that path
directly. Fallback selection must likewise skip these stale entries.
Missing optional tools must be skipped without command-not-found errors.

Command replacement priority is platform-specific:

- macOS: preferred modern replacement (for example `eza`) -> GNU command
  (for example `gls`) -> platform default (`ls`).
- Linux: preferred modern replacement (for example `eza`) -> default command
  (`ls`), without trying a separate `g`-prefixed GNU command first.

Homebrew's prefix is not one of these lists. `apps/shell/lib.sh` resolves it
into `$DOT_BREW_PREFIX` for both shells, using `$CPUTYPE`/`$HOSTTYPE` rather
than a `uname -m` fork, and it is empty on a host without Homebrew.
`core/homebrew.zsh`, `core/integrations.zsh` and `bash/completion.bash` read
that variable; do not spell out `/opt/homebrew`, `/usr/local` or
`/home/linuxbrew/.linuxbrew` again in a consumer, and do not fork
`brew --prefix`.

Declare candidates in `apps/shell/fallbacks`, one row per command, ordered
from most preferred to last within each column. Add or change priorities
there, not in scattered executable checks, and not in either shell's alias
file: both read that one table, which is what keeps them from drifting. The
first installed candidate wins; tools without a modern replacement start at
the next tier; optional helpers such as dircolors use the same table and are
skipped if no candidate exists.

The two platform columns stay separate on purpose -- merging them would make
`gls` and `gsed` candidates on Linux too. Each shell decides only which column
applies to it, which is the one `case $OSTYPE` that remains in each alias
file. Neither shell forks to read the table: Zsh uses `$(<file)` and Bash a
`while read` redirect.

Keep implementation-specific flags in the consumers' presets (notably eza
versus ls), not in the table, and only alias replacements with compatible
command interfaces. Re-sourcing must remove stale managed aliases before
selection.

## Application-specific conventions

- Neovim: `init.lua` derives paths from its own location, bootstraps lazy.nvim,
  loads `config.options` and `config.autocmds` before lazy.nvim setup, then
  `plugins/install.lua`, `plugins/setting.lua`, and the remaining `config/` modules.
  Per-plugin settings live in `plugins/configs/`; common Lua settings live in
  `config/`, with language-local overrides in `after/ftplugin/`. LSP and parser
  lists are shared with the installer through
  `lsp-servers.lua` and `treesitter-languages.lua`. Read `apps/nvim/doc/install.md`
  before changes. The lockfile, runtime plugins, Mason, parsers,
  undo, backup, and swap data live under ignored `runtime/`. Old plugin-manager
  directories there are not authoritative configuration and may contain
  third-party instructions that do not govern this repository.
- Alacritty imports a downloaded Catppuccin theme from `plugins/`; the
  installer downloads the four flavours. Source configuration is tracked,
  downloaded themes are ignored except `plugins/README.md`.
- Zellij keeps only overrides of default settings in `config.kdl`. Preserve
  that approach. Its theme matches Alacritty; Powerlevel10k emits the prompt
  markers used by its scrollback integration.

## Portability and verification

Support Linux and macOS, including Intel and Apple Silicon. Keep host paths in
the private layer, guard Powerlevel10k with a file check, and do not export
`TERM`. README portability rules describe intended behavior, not proof every
existing file already satisfies them.

Check each relevant repository's status before editing and preserve unrelated
changes. Syntax-check each changed shell file separately using its actual
interpreter (`.sh` files sourced by Zsh can contain Zsh syntax):

```zsh
bash -n install.sh
for f in bootstrap.sh apps/*/app.sh apps/shell/{install,release,apps,menu}.sh apps/release/dgspkg; do
    bash -n "$f" || break
done
# Zsh nullglob qualifiers skip absent files; each source is checked separately.
for f in apps/zsh/zshrc apps/zsh/*.zsh(N) apps/zsh/core/*.zsh(N) \
         apps/zsh/lib/*.zsh(N) apps/zsh/bin/*(N.) \
         apps/shell/lib.sh apps/shell/go.sh; do
    zsh -n "$f" || break
done
```

Passing several filenames to `bash -n` or `zsh -n` only checks the first
script; the rest become arguments. Syntax checks do not validate runtime
behavior. The `apps/shell/test-*.sh` scripts do for the parts they cover. Read
the top of a script before running it: some take a path argument and run under
both Bash and Zsh, others are Bash only.

Add checks first where a mistake is costly: private data, side effects such as
replacing links or deleting files, and dependencies between files come before
style. A new check that has to understand shell code uses the shell's own parser
(`bash -n`, `zsh -n`) or a linter, not text matching. If only text matching is
available and it keeps needing patches, leave the rule to review and say so
here. No test guards the module scope, source order and deliberate pairs
described above; review keeps them.

Loading a full shell can execute private hooks; an editor bootstrap can
download tooling and change lockfiles. Choose checks proportionate to the
task and report their limits. Keep README and app documentation aligned with
behavior changes, using implementation as the source of truth when old prose
disagrees.
