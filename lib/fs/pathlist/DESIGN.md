<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/fs/pathlist: directory lists in a variable

Functions for the colon-separated lists the shell and other programs read from a variable: `PATH`,
`MANPATH`, `FPATH`, `INFOPATH`, `LD_LIBRARY_PATH`, `PYTHONPATH` ... Each takes the variable's *name* and
changes it in place (its export attribute is kept), except `array`, which only reads it.

| function | meaning |
|---|---|
| `fs.pathlist.prepend VAR DIR...` | put the DIRs first, in the order given; a DIR already there is moved, not repeated |
| `fs.pathlist.append VAR DIR...` | put the DIRs last, in the order given; a DIR already there is moved |
| `fs.pathlist.remove VAR DIR...` | remove every entry equal to one of the DIRs |
| `fs.pathlist.contains VAR DIR` | status 0 when DIR is an entry |
| `fs.pathlist.dedupe VAR` | keep the first copy of each entry |
| `fs.pathlist.array VAR OUT` | the entries into the data.array OUT (replaced), empty entries kept; VAR is only read, not changed. An unset VAR gives no entries and status 1; a set but empty VAR gives one empty entry |

Status: 0 done or found; 1 nothing to do (`remove` matched nothing, `dedupe` found no duplicates,
`contains` did not find it, `array` was given an unset VAR); 2 a bad variable name, no DIR, or an empty DIR given to `prepend`/`append`; for `array`, a bad VAR or OUT, an OUT that is not an array, or the wrong number of arguments.

## Decisions

- **A library of its own, not `fs.path.list.*`.** The loader would map `fs.path.list.prepend` to
  `lib/fs/path/list/prepend`, but the test runner only finds `test/unit/<library>/<function>.test.sh`, so a
  nested module could not have its tests (and `test_perf`) found.
- **Comparison.** Entries are compared with trailing slashes dropped (`/usr/bin/` is `/usr/bin`) but are
  otherwise exact strings: no `~` expansion, no normalisation, no symlinks. The entry is kept as it was
  written; only the comparison ignores the slash.
- **Empty entries.** An empty entry means the current directory to the shell. `prepend` and `append` never
  create one (an unset or empty VAR becomes just the DIRs, with no stray `:`) and refuse an empty DIR.
  `remove` deletes empty entries only when given `''`; `dedupe` keeps at most one.
- **Unset VAR.** `remove` and `dedupe` leave an unset VAR unset (status 1); `prepend` and `append` create it.
- **Speed.** Each function reads the variable once with `eval` (the name is checked with `is.varname`
  first; the value only passes through variables), walks it with `${x%%:*}` / `${x#*:}`, and writes it
  once. `remove` and `dedupe` keep the DIRs (or the entries seen so far) in a `:a:b:` string, so each entry
  costs one `case` test, not a loop. One file for every shell; temporaries (`__pl_`, `__plp_` ...) are unset
  on return.
- **`array` is one file for every shell**: `env.get` reads the variable and `str.split` splits it on `:`, so it
  gets `str.split`'s zsh version as well. It was `env.paths` in lib/env.

Tests: `test/unit/fs/pathlist`. The `dash` target runs `/bin/dash` against the defaults; all of them pass.
