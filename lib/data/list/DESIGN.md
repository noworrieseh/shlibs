<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data/list: Lisp-style lists

Lisp-style list functions on top of `data.array.*` (lib/data/array). A list is an ordered sequence of text
elements; the empty list is an empty array (`data.list.list NAME`). A name that is not an array, an
absent one included, is status 2, as in `data.array.*` (it used to count as the empty list). There are
no dotted pairs and no nested lists: an array element is a string, so a list cannot hold another
list. That rules out `caar`/`cdar`, `assoc`, `mapcar` and `filter`; use `data.list.nth`, `data.list.member`,
`data.list.position` and `data.list.remove` for the flat-list operations.

## API

A list is passed by name, as with `data.array.*`. A result list is written into a destination array,
which must already be a data.array (declare it with `data.array.local`; status 2 otherwise) and is replaced (never printed, since a shell cannot print an array). A scalar result
goes into the optional last OUTVAR or is printed. The destination is the last argument everywhere
except `data.list.list`, which takes its values after the destination.

| function | meaning |
|---|---|
| `data.list.list DST [VALUE...]` | DST holds VALUEs in order |
| `data.list.cons VALUE LIST DST` | VALUE followed by the elements of LIST; DST may be LIST, which prepends in place |
| `data.list.car LIST [OUTVAR]` | first element (status 1 for the empty list) |
| `data.list.cdr LIST DST` | all but the first element; the empty list stays empty; DST may be LIST |
| `data.list.first LIST [OUTVAR]` | another name for `data.list.car` |
| `data.list.rest LIST DST` | another name for `data.list.cdr` |
| `data.list.cadr LIST [OUTVAR]` | second element (status 1 when there is no second) |
| `data.list.cddr LIST DST` | all but the first two elements; DST may be LIST |
| `data.list.length LIST [OUTVAR]` | number of elements |
| `data.list.nth LIST INDEX [OUTVAR]` | 0-based element; a negative INDEX counts from the end |
| `data.list.nthcdr LIST INDEX DST` | LIST from INDEX on; a negative INDEX counts from the end; DST may be LIST |
| `data.list.last LIST [OUTVAR]` | last element (status 1 for the empty list) |
| `data.list.butlast LIST DST` | all but the last element; DST may be LIST |
| `data.list.append LIST... DST` | concatenate the lists in order; at least one LIST; DST may not be a source |
| `data.list.reverse LIST DST` | elements in reverse order; DST may be LIST, which reverses in place |
| `data.list.null LIST` | status 0 when the list is empty, 1 otherwise |
| `data.list.member VALUE LIST DST` | the tail from the first element equal to VALUE (status 1 when absent, DST empty) |
| `data.list.position VALUE LIST [OUTVAR]` | 0-based index of the first element equal to VALUE (status 1 when absent) |
| `data.list.remove VALUE LIST DST` | a copy without every element equal to VALUE; DST may be LIST |

Status: 0 ok; 1 not found (`car`, `cadr`, `last`, `null`, `member`, `position`), with the output
left empty; 2 for a bad array name, OUTVAR, index or argument count. `remove` returns 0 whether or
not VALUE was present, as in Lisp. VALUE is compared as literal text (`[ "$a" = "$b" ]`), never as
a glob or pattern.

## Files (naming rule: see AGENTS.md)

Every function is a single default file; there are no `.bash` or `.zsh` variants. The
work is done by `data.array.*`, whose per-shell variants are already the fast ones. All files are POSIX
sh: no `local`, no arrays, no `[[ ]]`. Temporaries are prefixed `__data_list_`, so a caller's
variables cannot collide with them (lib/data/array and lib/version now use `local`s instead).

`first` and `rest` are aliases, not copies: the module imports `data.list.car`/`data.list.cdr` and sets
`SHLIBS_ALIAS`, so `data.list.first` and `data.list.car` are the same function.

## Representation

A list is an `data.array.*` array, so a native bash/zsh array can be handed to these functions, but code
that may run under `dash` must create lists with `data.list.list` or `data.array.declare`. Every function goes
through `data.array.*`; none of them touches `${a[i]}`, `a=(...)` or `${#a[@]}`.

Destinations must exist and are replaced: `data.array.clear` empties a destination before it is filled, and
`data.array.slice`/`data.array.reverse` replace it directly. `data.list.list` uses `data.array.clear` plus one
`data.array.append`; `data.list.cdr`, `cddr`, `nthcdr` and `butlast` are `data.array.slice`; `data.list.car`, `cadr`,
`nth`, `last` and `length` are one `data.array.get`/`data.array.length`; `data.list.null` is `data.array.length` plus a
status. `append`, `member`, `position` and `remove` scan with `data.array.get` and build with
`data.array.append`/`data.array.set`, one element at a time.

## Decisions and limits

- **`cons` prepends; it does not make a pair.** With arrays as lists there is no separate cons
  cell, so `(cons 1 '(2 3))` is `(1 2 3)` and `cdr` of that is `(2 3)`. A proper list is the only
  representation.
- **Destination last.** `cons`, `cdr`, `nthcdr`, `append`, `reverse`, `butlast`, `member` and
  `remove` take the destination last, as `data.array.slice` and `data.array.copy` do. `data.list.list DST
  VALUE...` is the exception, because the number of values is open-ended.
- **Destination may be a source** for operations that read the source before writing (`cons`,
  `cdr`, `cddr`, `nthcdr`, `butlast`, `reverse`, `remove`, and `member` when it finds VALUE).
  `append` clears DST first, so a source may not also be DST (status 2); a source may repeat.
- **`member` on no match clears DST**, even when DST is LIST, because the result is the empty
  list. That matches the OUTVAR convention for a missing value.
- **Aliases:** `first` and `rest` exist because they read better in code that thinks in Lisp; they
  cost no extra call.
- **Why no `mapcar`/`filter`:** a function passed by name is a shlibs alias in most code, and an
  alias only expands where the text is parsed, not through `"$func"`. A callback API would need a
  shell-specific calling convention or `eval`; both are worse than using a loop.
- **Performance:** a list operation is a handful of `data.array.*` calls (about 30 to 300 us), and the
  scan/build operations cost one `data.array.get`/`data.array.append` per element. The `dash` default copies
  elements one at a time in `data.array.slice`, so its budgets are higher; `test_perf` says why.

## Tests

`test/unit/data/list/*.test.sh`, one file per function, all shells. They use
`test/unit/data/array/_helpers.sh` for `contents` and cover the empty/absent list, destination
replacement and aliasing with the source, text that needs quoting, bad names/indices, the `dash`
default, and `shell.compat` where useful. Every file has a `test_perf`; the `dash` target runs
`/bin/dash` against the default files and all of them pass.
