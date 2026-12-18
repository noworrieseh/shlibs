<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/fs/path: path strings

Everything except `fs.path.realpath` is a pure string function: it does not touch the filesystem and does
not run a process. `fs.path.realpath` reads the filesystem (see below).

## Functions

| function | meaning |
|---|---|
| `fs.path.normpath PATH [OUTVAR]` | normalise lexically: collapse slashes, drop `.`, cancel `name/..`; a relative path stays relative and keeps the `..` it cannot cancel (`../a/../b` → `../b`); `..` at the root stays at the root; empty result → `.` |
| `fs.path.abspath PATH [OUTVAR]` | `$PWD/PATH` (when relative), then `normpath` (symlinks are not resolved) |
| `fs.path.realpath PATH [OUTVAR]` | the physical absolute path, every symlink resolved; PATH must exist, but its last component may be missing if its directory exists |
| `fs.path.basename [-s SUFFIX] [-v VAR] PATH [OUTVAR]` | the last component, trailing slashes ignored; `-s` strips SUFFIX unless it is the whole name |
| `fs.path.dirname [-v VAR] PATH [OUTVAR]` | everything before the last component, as dirname(1) (`a` → `.`, `a//b` → `a`) |
| `fs.path.split PATH DIRVAR BASEVAR` | `dirname` and `basename` in one call |
| `fs.path.trimslash PATH [OUTVAR]` | remove trailing slashes; `/` stays `/` |
| `fs.path.isabs PATH` | status 0 when PATH starts with `/` |
| `fs.path.join [-v VAR] PART...` | join with `/` (os.path.join): an absolute part restarts, empty parts are skipped, not normalised |
| `fs.path.ext PATH [OUTVAR]` | extension of the last component with its dot (`a.tar.gz` → `.gz`, `a.` → `.`); leading dots don't count (`.bashrc` → none) |
| `fs.path.stem PATH [OUTVAR]` | last component without its extension (`a.tar.gz` → `a.tar`) |
| `fs.path.chext PATH EXT [OUTVAR]` | replace (or add) the extension; EXT with or without its dot; empty EXT removes it |
| `fs.path.relpath PATH [BASE [OUTVAR]]` | PATH relative to BASE (default or `''`: `$PWD`), lexically |
| `fs.path.commonpath [-v VAR] PATH...` | longest common path by whole components (`/usr/lib /usr/local/lib` → `/usr`) |
| `fs.path.isunder PATH DIR` | status 0 when PATH is DIR or inside it (lexical; `/ab` is not under `/a`) |
| `fs.path.parts PATH ARRAY` | components into an `data.array.*` array; absolute paths start with `/`; `.` and empty components dropped, `..` kept |
| `fs.path.depth PATH [OUTVAR]` | number of components, not counting the root, `.` or empty ones |
| `fs.path.expanduser PATH [OUTVAR]` | expand a leading `~`, `~/`, `~user`, `~user/` |

## Conventions

- **Output.** A function with a fixed number of arguments takes its output variable as the *last* argument
  (AGENTS.md). `basename` and `dirname` also accept `-v VAR` for older callers; giving both `-v` and an
  OUTVAR is a usage error. `join` and `commonpath` take any number of paths, so they use `-v VAR` only.
  Without an output variable the result is printed.
- **Status.** 0 success; 1 empty PATH, nothing found (`ext` with no extension, `commonpath` of relative
  paths with nothing in common, an unknown `~user`, a missing directory for `realpath`), or false
  (`isabs`, `isunder`); 2 usage error (bad option, bad variable name). When status is 1 because nothing
  was found, the output variable is set to the empty string (unless noted: `expanduser` returns PATH as it
  was).
- **Options** are read with a `case` loop, not `getopts`, so OPTIND is untouched and the usual call with no
  option costs one `case` test. `--` ends the options: use it before a PATH that starts with `-`.
- **No leaked globals.** The portable files use temporaries with a per-function prefix (`__pn_`, `__bn_`,
  `__dn_`, `__pj_` ...) and unset them before storing the result: the result is moved into the positional
  parameters (`set -- "$result" "$outvar"`), the temporaries are unset, and `__shell_retvar` is the
  last command, so its status is the function's and an OUTVAR may even have a temporary's name.
- **Modules call each other by their public names** (`fs.path.normpath`, not `__fs_path_normpath`), after
  importing the module at the top of their own file, so that the alias exists before the calling
  function is read (the rule in AGENTS.md).

## Lexical, not physical

`normpath`, `abspath`, `relpath`, `commonpath` and `isunder` work on the string: `a/link/..` is `a` even when
`link` points elsewhere, exactly as Python's os.path.normpath. That is what makes them fast and usable on
paths that do not exist; when symlinks matter, run the paths through `fs.path.realpath` first (especially
for `isunder` as a safety check). A leading `//` (which POSIX lets a system give a special meaning) is
treated as `/`.

## fs.path.realpath

- Default (bash, sh): a symlink in the *last* component is followed with `readlink` (the only process,
  run only for a link; at most 40 links, else status 1). The directory part is then resolved with
  `CDPATH= cd -P`, whose `$PWD` is the physical path; the caller's `$PWD` and `$OLDPWD` are put back. So
  a plain file or directory costs no process.
- zsh: `${PATH:A}` resolves everything itself (no `cd`, so no `chpwd` hooks); a result that is still a
  link (a loop) is status 1.
- `shlibs.realpath` (deprecated, lib/deprecated/shlibs) is the older helper, which runs in a subshell; scripts should
  use `fs.path.realpath`.

## fs.path.expanduser

`~user` is expanded by the shell's own tilde expansion through `eval`, but only after the name is checked
to hold nothing but portable user-name characters (letters, digits, `.`, `_`, `-`, not starting with
`-`), so no caller text other than a user name reaches `eval`. In zsh an unknown `~user` is an error
rather than a word left alone, so `expanduser.zsh` runs the eval inside `{ } always { TRY_BLOCK_ERROR=0 }`.
zsh's `$userdirs` is not used: on macOS it lists only `/etc/passwd`, not Directory Services users.

## Files (naming rule: see AGENTS.md)

| module | default | per-shell |
|---|---|---|
| `normpath` | string loop over components | `.zsh`: `${(s:/:)}` into an array stack, about 1.5× faster in zsh |
| `basename`, `dirname` | case loop | `.zsh`: `${1:t}` / `${1:h}`, about 2× faster in zsh |
| `trimslash` | case loop | `.zsh`: extended glob `(/##)` |
| `expanduser`, `realpath` | eval / `cd -P` | `.zsh`: see above |
| all others | one file for every shell | — |

The old `abspath.bash`, `abspath.zsh`, `basename.bash`, `dirname.bash` and `trimslash.bash` were removed:
measured in bash 5.3 the portable code is faster (`basename` 67 µs against 175, `trimslash` 48 against 123,
whose `shell.option.enable extglob` round trip cost more than the loop), and `abspath` now gets zsh's speed from
`normpath.zsh`.

`path/__init__` imports `normpath` first; every module also imports what it uses at the top of its file.

The zsh component stack is the one native array here: a version using `data.array.append`/`get`/`remove_at`/`join`
measured 397 µs/call in zsh against 80 µs/call for `${(s:/:)}` with a native stack (the portable string
loop measured 119 µs/call in the same zsh), so the native fast path stays.

## Fixed

- The portable `abspath` (bash3, sh) took the empty component of `//` as the parent: `/a//../b` gave `/a/b`
  instead of `/b`, and `/a//b` was not collapsed. It also used `local` and `printf -v`, which are not
  POSIX. It is now `normpath` of `$PWD/PATH`, the same algorithm in every shell.
- The portable `trimslash` returned 0 for an invalid OUTVAR (its `unset` after `__shell_retvar` replaced
  the status), and every `trimslash` returned 0 for an empty PATH.
- The portable `basename` and `dirname` leaked `__rc`; the `dirname` perf test passed `v` as an argument
  `dirname` then ignored, so it measured printing. The undocumented `basename PATH SUFFIX` form is gone
  (the second argument is now OUTVAR; use `-s`).

Tests: `test/unit/fs/path` (one file per module, each with `test_perf`). The `dash` target runs
`/bin/dash` against the defaults; all of them pass.
