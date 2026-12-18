<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/var: variables by name

Read or assign a variable whose name is held in another variable, without each caller writing its own
`eval`. For ordinary (scalar) variables; arrays and maps have `lib/data/array` and `lib/data/map`.

| function | meaning |
|---|---|
| `var.get NAME [OUTVAR]` | the value of NAME, in OUTVAR or printed; status 0 when NAME is set (also to an empty string), 1 when it is unset (the value is then empty, and OUTVAR is cleared), 2 for a bad NAME or OUTVAR |
| `var.set NAME VALUE` | assign VALUE to NAME; status 0, 1 when NAME is read-only (bash 4.4+ and zsh; see below), 2 for a bad NAME or not exactly two arguments |

Names are checked with `is.varname` before they reach `eval`, so `var.get 'x;rm -rf ~'` returns 2
and runs nothing. Values are only ever copied (`eval "NAME=\$2"`, `printf -v`), never evaluated: a
value like `$(touch x)` is stored as it is.

Both work in the caller's scope, like a plain `NAME=VALUE` or `$NAME`: called from a function that has
a `local NAME`, they read and assign that local; otherwise the global.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `get` | every shell | one `eval` reading `${NAME-}` and `${NAME+x}`, then OUTVAR assigned or the value printed |
| `set` | bash 3.2, `dash` | `eval "NAME=\$2"` |
| `set.bash` | bash 4.3+ | `printf -v`; from bash 4.4 a nameref's `${ref@a}` shows the `r` attribute first |
| `set.zsh` | zsh | `${(Pt)NAME}` (`scalar-readonly`) checked first, then `eval "NAME=\$2"`: `typeset -g` reaches a caller's local too, but on a NAME that is already an array or a map it fails with "inconsistent type for assignment", and a typeset error aborts a zsh script |

`get` writes the output out rather than calling `shell.retvar`: the call is mostly function calls
already, and a second one cost about 6 us.

## Read-only variables

Assigning a read-only variable is the shell's own error, and shells react differently (see
`lib/data/map/DESIGN.md`, "Read-only maps"): bash 5 skips the rest of the calling function and line, bash 3.2
prints "readonly variable" and returns 1, a POSIX shell (`dash`, dash) exits. So `var.set` looks first
where that is cheap: bash 4.4+ (`${ref@a}` contains `r`) and zsh (`${(Pt)NAME}` contains `readonly`)
return 1 and change nothing. POSIX has no cheap test (only `readonly -p` in a command substitution, a
process per call), so the default, used by bash 3.2 and `dash`, leaves it to the shell; bash 4.3 has no
`@a` and does too.

## Tests

`test/unit/var/get.test.sh` and `set.test.sh`, all shells: values with `$(...)`, backticks, spaces and
newlines round-trip unevaluated; unset versus empty; a caller's local; bad names and argument counts;
read-only (in a subshell for bash 3.2 and `dash`, where the shell's own error may exit). The `dash` target
runs `/bin/dash` against the default `get` and `set` files; all of them pass. Measured on macOS:
`var.get` about 20-23 us, `var.set` 7-14 us.
