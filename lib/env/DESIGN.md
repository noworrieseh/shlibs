<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/env: the script's environment

Environment variables, `.env` files, the session and the user. Which shell is running is lib/shell
(`shell.name`, `shell.version`, `shell.isbash`, `shell.isbash3`, `shell.iszsh`, `shell.isinteractive`, `shell.islogin`). Random numbers
are in lib/rand. The machine itself (OS, architecture, CPUs, host name, distro, vendor) is lib/sys.

## Variables

| function | meaning |
|---|---|
| `env.get [-d DEFAULT] NAME [OUTVAR]` | the value; an unset NAME gives `''` and status 1 (set but empty is status 0); `-d` gives DEFAULT, status 0, for an unset NAME |
| `env.set NAME VALUE` | assign; VALUE never passes through eval |
| `env.unset NAME...` | unset; nothing is unset if one NAME is refused |
| `env.export NAME [VALUE]` | export (assigning VALUE first when given), in the global scope |
| `env.isset NAME` | set, even if empty |
| `env.isexported NAME` | set and exported |
| `env.default NAME VALUE` | assign only when unset or empty (`: "${NAME:=VALUE}"`, checked) |
| `env.require [-q] NAME...` | status 1, and one line `env.require: not set: A B` on stderr, when any is unset or empty |
| `env.names [OUT]` | the exported names: into the data.array.* array OUT (emptied first), or, with no OUT, printed one per line (nothing printed when none is exported) |
| `env.vars [MAP]` | the environment as a data.map: each exported name a key, its value the value, added to the map MAP (an existing key is overwritten, every other key kept; MAP is created when its name is free) or, with no MAP, printed as `NAME=VALUE` lines. An exported name with no value is a key with the empty value. Status 0; 1 for a read-only MAP; 2 for a bad MAP name or a name taken by something that is not a map |
| `env.paths NAME OUT` | the entries of the colon-separated list in NAME into the data.array OUT (replaced), empty entries kept; an unset NAME gives no entries and status 1, a set but empty NAME gives one empty entry. Status 0; 2 for a bad NAME or OUT, an OUT that is not an array, or the wrong number of arguments |
| `env.load [-o] [-n] FILE` | read a `.env` file without running it (below) |
| `env.save FILE NAME...` | write NAMEs as a `.env` file that `env.load` reads back |
| `env.with NAME=VALUE... -- COMMAND [ARG...]` | run COMMAND with the NAMEs set and exported, then put each back (value and export state, or unset) |

Every NAME is checked with `shlibs.isvarname` before it reaches `eval`, and values only ever pass through
variables. `set`, `unset`, `export`, `default`, `load` and `with` also refuse the names in `__env_special`
(status 2, or 1 with a message for `load`): bash's and zsh's read-only and acting variables (`UID`,
`EUID`, `PPID`, `BASHOPTS`, `RANDOM`, `SECONDS`, `OPTIND` ...; assigning a read-only one is a fatal error
in POSIX mode, and zsh's `UID` tries to change the user), shlibs' own `SHLIBS_*`, and `__*` internals.

### .env files (`env.load`)

```
# comment                     (blank lines too)
NAME=value                    unquoted: blanks around the value and a ` #comment` are dropped
NAME='value'                  literal
NAME="va\"lue\n"              escapes \" \\ \$ \n \t \r
export NAME=value             the prefix is accepted
```

Nothing is expanded (`$HOME` stays `$HOME`) and nothing is run: `$(...)` and backquotes are text. A quoted
value ends on its own line; after the closing quote only blanks or a comment may follow. CR LF line ends
are accepted. The whole file is parsed before anything is assigned, so a bad line (reported as
`env.load: FILE:LINE: reason` on stderr, status 1) changes nothing. Variables already set are kept unless
`-o`; the loaded ones are exported unless `-n`. `env.save` writes `NAME="..."` with `\ " $` newline, tab and
CR escaped, which `env.load` decodes back to the same values.

### env.with

`NAME=value command` is exact for an external command, but for a function or builtin POSIX lets the
assignment outlast the call, and bash does exactly that in POSIX mode (the sh target). `env.with` saves
each NAME (set or not, its value, exported or not), sets and exports it, runs COMMAND in the current shell,
then restores: an unset NAME is unset again, an unexported one is unset and reassigned so it is no longer
exported. The saved state lives in variables named by nesting depth (`__ewt_<depth>_...`), so COMMAND may
call `env.with` itself. Status is COMMAND's.

## Session

| function | status 0 / result |
|---|---|
| `env.issh` | the POSIX target (`SHLIBS_SHELL_INT` is sh) |
| `env.istty [FD]` | FD (default 1) is a terminal |
| `env.usecolor [FD]` | colour output: no if `NO_COLOR` is set; yes if `CLICOLOR_FORCE` is set and not 0; no if `TERM` is dumb or unset; else whether FD is a terminal |
| `env.isci` | `CI` set and not `false`/`0`, or `JENKINS_URL`, `TEAMCITY_VERSION`, `TF_BUILD`, `CODEBUILD_BUILD_ID`, or `BUILD_ID` with `BUILD_NUMBER` |
| `env.isssh` | `SSH_CONNECTION`, `SSH_CLIENT` or `SSH_TTY` set |

Library code still should not branch on the shell with these or with the `shell.is*` functions: put the
difference in a `.bash` / `.zsh` file or behind `shlibs.compat` (AGENTS.md). They are for scripts.

## User

| function | result |
|---|---|
| `env.uid [OUTVAR]` | the effective uid: `$EUID` (bash, zsh; no process), else `id -u` (dash has no `$EUID`, so one process) |
| `env.isroot` | status 0 when the uid is 0 |
| `env.user [OUTVAR]` | `$USER`, else `$LOGNAME`, else `id -un` |
| `env.home [OUTVAR]` | `$HOME`, else the user's home from the user database (`fs.path.expanduser "~user"`) |
| `env.tmpdir [OUTVAR]` | `$TMPDIR` if it is a writable directory (trailing `/` dropped), else `/tmp`; status 1 when neither is writable |

## Files (naming rule: see AGENTS.md)

| module | default | per-shell |
|---|---|---|
| `isexported` | a child `/bin/sh` is asked for `${NAME+x}` (exact: a child sees only exported variables; one process) | `.bash` (4.4+): `${NAME@a}`, falling back to the default on 4.3; `.zsh`: `${(Pt)NAME}`; no process |
| `names` | `export -p`, one subshell; a value holding a newline and `export X=` text can add a name. The names are collected in `"$@"`, so printing them (no OUT) needs no array | `.zsh`: `$parameters`, no process; printed with `print -rl` |
| `rand`, `random` | aliases of lib/rand (`SHLIBS_ALIAS`) | — |
| all others | one file for every shell | — |

`names.zsh` declares its working array with `data.array.local` (an alias for `local -a` in zsh), as
AGENTS.md requires for arrays in `lib`; the portable defaults keep plain `local`, because there
`data.array.local` makes a global proxy array.

`vars` is one file for every shell and takes its names from `env.names`, so it uses that module's
per-shell version too. It reads each value from its variable (never from eval'd `export -p` text) and
stores the pair with `data.map.set`; the array of names is undeclared and the cursor freed before it
returns, since in sh and bash 3.2 they are global.

`paths` is one file too: `env.get` reads the variable and `str.split` splits it on `:`, so it gets
`str.split`'s zsh version as well. It only reads the list; the functions that change `PATH`-style
variables in place are `lib/fs/pathlist`.

`__env_special` and `__env_cr` (a carriage return, from `$'\r'` with no process where the shell has it, else
one `printf` when `set` is sourced) live in `set`; `unset`, `export`, `default`, `load`, `save` and `with`
import it. Temporaries in the default files use a per-function prefix (`__eg_`, `__eld_`, `__ewt_` ...) and
are unset before the result is stored.

Tests: `test/unit/env` (one file per module, each with `test_perf`). The `sh` target runs `/bin/dash`
against the defaults. The `env.uid` / `env.isroot` perf budgets allow the one `id -u` process dash needs.
