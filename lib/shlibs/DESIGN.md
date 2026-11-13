# lib/shlibs: the core

The loader (`./shlibs`) sets `SHLIBS_SHELL` (`bash`, `zsh`), `SHLIBS_SHELL_INT` (which implementation files to
use: `bash`, `bash3`, `zsh`, and `sh` when bash runs in POSIX mode, detected from `$SHELLOPTS`, as
`/bin/sh` does on macOS; see AGENTS.md), `SHLIBS_SHELL_VERSION`, `SHLIBS_SRC`, `SHLIBS_CALLER` and
`SHLIBS_LIB`, defines `shlibs.import`, and imports this library. Run as a command it is the `shlibs` tool
(`list`, `info`, `add`, `remove`, `help`, `clean`; no arguments prints the usage, the same as `--help`).

These functions are bash/zsh-style code (aliases, `local`, `[[ ]]`): the core does not load in dash or
ksh yet. Making it POSIX is a separate job from the libraries.

| function | meaning |
|---|---|
| `shlibs.import LIB[.FUNC]` | find the implementation file (`FUNC.<SHLIBS_SHELL_INT>`, else `FUNC`), source it, and create the alias `lib.func` for `__lib_func`; a directory is imported through its `__init__`. A file may set `SHLIBS_ALIAS` to bind a different function. A module whose alias exists is skipped (see below) |
| `shlibs.install LIB` | copy a library from `SHLIBS_SOURCES` (directories, or http with wget) into `SHLIBS_LIB` |
| `shlibs.register NAME MODULE` / `shlibs.hasmodule NAME` | make a second alias for a module; test whether an alias exists |
| `shlibs.map FN DEST` | create a function `FN` that calls `DEST` |
| `shlibs.hasfunc FILE FN` / `shlibs.getfunc FILE` | whether a file defines a function; list its functions (a clean sub-shell sources the file) |
| `shlibs.log MSG...` | debug output to stderr when `SHLIBS_DEBUG` is set |
| `shlibs.isvarname NAME` | status 0 when NAME is a valid variable name (not empty, a letter or `_` first, then letters, digits, `_`), else 1. The one name check: every function that takes an OUTVAR, array or map name uses it before the name reaches `eval`. POSIX, about 2.5-4 us a call; `shlibs/__init__` imports it first |
| `shlibs.retvar VAR VALUE [FLAG]` | assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` |
| `shlibs.compat CMD...` | run CMD with bash-style semantics (see below) |
| `shlibs.optionuse OPT...` / `shlibs.optiondone` | turn shell options on and put them back; per-shell files (`.bash`, `.zsh`, `.ksh`; `.bash3` sources `.bash`) and a POSIX default that handles `set -o` options only (no shopt in sh; one subshell per call) |
| `shlibs.pwd`, `shlibs.realpath`, `shlibs.dirname`, `shlibs.basename`, `shlibs.which`, `shlibs.parentshell`, `shlibs.running` | small helpers used by the loader and the command line |
| `shlibs.cmdline` | the command line of `./shlibs`: parses the usage in the `shlibs` header with docopts and dispatches |

## `shlibs.compat`

`compat` (default) is `"$@"`. `compat.zsh` does `emulate -L zsh; setopt ksh_arrays sh_word_split
typeset_silent` and then `"$@"`, so code written for bash (0-based arrays, `for x in $str`, a repeated
`local`) runs unchanged in zsh, with the caller's options restored on return. Functions that such code
calls (`map.*`, `array.*`, `str.*`) must also work under those options; the zsh implementations use
`setopt localoptions noksharrays` wherever they expand arrays.

## Each module is imported once

A module whose alias exists is already loaded, so `shlibs.import` skips it. Modules import what they
need themselves, so the same module is asked for many times (`shlibs.import sys` asks for
`sys.archinfo` eight times, and before this check each of those re-sourced the whole of `lib/map`):
skipping took `shlibs.import sys` from 15-39 ms to 2-9 ms (macOS, all four shells), and lets a file set
up state when it is sourced without guarding against a second run. A library directory has no alias of
its own, so its `__init__` is sourced each time and imports only the modules that are missing.

The exception is the bootstrap. Before the library exists, the `shlibs` script sources
`lib/shlibs/log`, `install` and `import` itself and makes their aliases, listing each in
`__shlibs_bootstrapped`. `shlibs.import` replaces a listed alias's module the first time it is asked
for (`shlibs/__init__` does that) and drops it from the list, so after start-up the list is empty and
every alias is treated alike.

## Import order and aliases

An alias only exists for code parsed after the import, so a function that calls another module's alias
needs that module imported first. `shlibs/__init__` imports `retvar` and `compat` before `cmdline` for this
reason (cmdline imports docopts, which needs them).

## Known bugs (marked `xfail_on` in test/unit/shlibs)

- `register`: `__init__` imports it before `hasmodule`, so the `hasmodule` alias does not exist yet.
- `dirname` adds `./` to a relative path (`a/b` gives `./a`).
- `install` copies a dotted name to the wrong level (`outer.inner` lands in `lib/inner`).
- `import` returns 0 for a library that does not exist.
- `map` expands `$@` unquoted, so an argument with spaces is split.
- `realpath` calls `print`, which only exists in zsh, to report a missing directory.

Tests: `test/unit/shlibs`.
