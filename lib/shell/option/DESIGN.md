<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/shell/option: shell options, saved and put back

A function that needs a shell option changed turns it on with `shell.option.enable` (or off with
`shell.option.disable`) and calls `shell.option.done` on every way out. Each call pushes one group of
undo commands onto a stack; `shell.option.done` pops the last group, whichever call pushed it.

```sh
shlibs.import shell.option
shell.option.enable noglob
for f in /dev/fd/*; do ...; done
shell.option.done
```

`shell.option.done` must run on every exit from the function that called `enable` or `disable`:
`return`, `break` out of a loop, and an error path.

## Functions

| function | what |
|---|---|
| `shell.option.enable OPT...` | turn each OPT on, remembering how to put it back; one group per call. Status 0; 1 for an unknown OPT (what was already changed is put back and nothing is pushed) |
| `shell.option.disable OPT...` | the same, turning each OPT off |
| `shell.option.names ARRAY` | the names of every option this shell reports (`set -o`, plus shopt names in bash or setopt names in zsh), into the data.array.* array ARRAY (it must exist and is emptied first) |
| `shell.option.state MAP` | every option this shell reports as a KEY and `on` or `off` in the data.map.* map MAP (it must exist and is emptied first) |
| `shell.option.done` | put back the options of the last group. Status 0; 1 if there is none |

OPT is a `set -o` name in every shell (`noglob`, `errexit`, `pipefail` ...), a shopt name in bash
(`extglob`, `nullglob` ...), and a setopt name in zsh.

## Files

`enable` and `disable` are one file each for every shell and call the shared `_option`:
`__shell_option_push ON OPT...` (`ON` 1 to turn the options on, 0 to turn them off). The push loop is
in `_option` (POSIX default), `_option.bash` and `_option.zsh`; `_option.ksh` starts from the default
(`shlibs.base`) and replaces only `__shell_option_was`. `done` puts a group back: `done` (POSIX
default), `done.bash` and `done.zsh`. `names` lists the options: the default reads `set -o` (a
subshell), `names.bash` combines `compgen -A setopt` and `compgen -A shopt`, and `names.zsh` reads the
parameter table's `options` array. `state` reports the same names with their state: the default parses
`set -o` (a subshell), `state.bash` parses `shopt` and `set -o`, and `state.zsh` reads the values in the
parameter table's `options` array.

`__init__` imports `enable`, `disable`, `names`, `state` and `done`. lib/shlibs no longer imports this
package.

## The stack

Every pushed group is the text of the commands that undo it (`shopt -s extglob;`, `set +o noglob;`,
`setopt noglob;` ...), so `done` is an `eval` of the last one. The stack is one global, and it belongs
to this package: `__SHLIBS_OPT_STACK`, a string with one entry per line in the POSIX default, an array
in bash and zsh. The name keeps its old `__SHLIBS_` prefix so that a stack pushed before a script
reloaded the library still unwinds.

## Decisions

- **Working values are locals.** The earlier version left `__ou_state`, `__ou_saved`, `__ou_opt`,
  `__od_rest` and `__od_last` behind as globals; the test `test_no_working_variable_is_left` checks
  that no `__sop_`, `__sod_` value survives a call.
- **POSIX default: no process for an option with a letter.** sh has only `set -o` options (no shopt).
  An option with a one-letter form is read from `$-` with a `case` (allexport `a`, notify `b`,
  noclobber `C`, errexit `e`, noglob `f`, hashall `h`, monitor `m`, noexec `n`, nounset `u`, verbose
  `v`, xtrace `x`). Only an option without one (`pipefail` ...) is read by `__shell_option_was`, one
  `$(set +o)` per option per call.
- **bash: no subshell.** `_option.bash` tests `shopt -q`, then `shopt -u`, then `set -o`; it is used
  on hot paths such as `fs.path.trimslash`. A failed option puts back what the group already changed
  and pushes nothing.
- **ksh93's `set +o` is one line.** It lists only the options that are on (`set --default
  --braceexpand --pipefail ...`), while `set -o` lists every option as `NAME  on|off`. Its
  `__shell_option_was` reads both; the one-letter options use the same letters as in sh, and the
  default's push loop and stack serve ksh as they are.
- **zsh `state` must not `emulate`.** `emulate -L zsh` resets the options to zsh's defaults while the
  function runs, so the `options` array would report those, not the caller's: `state.zsh` reads it
  without emulation. It also does not need `noksharrays`, because it spells out its associative keys
  and never indexes a native array by number. `names.zsh` may emulate: it reports only the keys, which
  emulation leaves alone.

## Tests

`test/unit/shell/option/{enable,disable,names,state}.test.sh` run in every shell of
`test/shells.conf`. They cover an option that was off and one that was on, shopt and `set -o` names,
several options in one group, nested groups (including `enable` then `disable` of the same option), a
group that fails halfway (nothing changes, nothing is pushed), a `set -o` option without a letter
(`pipefail`), and that no working variable is left behind. `names.test.sh` checks that a known option of each shell is listed,
that the array's old contents are replaced, and that a bad array name is refused. `state.test.sh` turns a
known option off and on and checks its `off`/`on` value, checks that it reports the same names as
`names`, replaces the map's old contents, and refuses a bad map name. The performance test
budgets `enable` + `done` and `disable` + `done` at 1000 us a pair; measured on this host they cost about
80 us a pair in each test shell. `names` forks once for `set -o` in sh (about 980 us), and twice for
`compgen` in bash (about 1.8 ms); in zsh and ksh it costs 170 and 680 us. `state` sets one map key per
option: about 1 ms in ksh, 2 ms in sh, 6 to 7 ms in bash and zsh, and 14 ms in bash 3.2, where the map
is the portable emulation.
