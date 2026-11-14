# lib/lisp: Lisp-style lists

Lisp-style list functions on top of `array.*` (lib/array). A list is an ordered sequence of text
elements; the empty list is an empty array, and an absent array counts as the empty list. There are
no dotted pairs and no nested lists: an array element is a string, so a list cannot hold another
list. That rules out `caar`/`cdar`, `assoc`, `mapcar` and `filter`; use `lisp.nth`, `lisp.member`,
`lisp.position` and `lisp.remove` for the flat-list operations.

## API

A list is passed by name, as with `array.*`. A result list is written into a destination array,
which is created or replaced (never printed, since a shell cannot print an array). A scalar result
goes into the optional last OUTVAR or is printed. The destination is the last argument everywhere
except `lisp.list`, which takes its values after the destination.

| function | meaning |
|---|---|
| `lisp.list DST [VALUE...]` | DST holds VALUEs in order |
| `lisp.cons VALUE LIST DST` | VALUE followed by the elements of LIST; DST may be LIST, which prepends in place |
| `lisp.car LIST [OUTVAR]` | first element (status 1 for the empty list) |
| `lisp.cdr LIST DST` | all but the first element; the empty list stays empty; DST may be LIST |
| `lisp.first LIST [OUTVAR]` | another name for `lisp.car` |
| `lisp.rest LIST DST` | another name for `lisp.cdr` |
| `lisp.cadr LIST [OUTVAR]` | second element (status 1 when there is no second) |
| `lisp.cddr LIST DST` | all but the first two elements; DST may be LIST |
| `lisp.length LIST [OUTVAR]` | number of elements (0 for an absent list) |
| `lisp.nth LIST INDEX [OUTVAR]` | 0-based element; a negative INDEX counts from the end |
| `lisp.nthcdr LIST INDEX DST` | LIST from INDEX on; a negative INDEX counts from the end; DST may be LIST |
| `lisp.last LIST [OUTVAR]` | last element (status 1 for the empty list) |
| `lisp.butlast LIST DST` | all but the last element; DST may be LIST |
| `lisp.append LIST... DST` | concatenate the lists in order; at least one LIST; DST may not be a source |
| `lisp.reverse LIST DST` | elements in reverse order; DST may be LIST, which reverses in place |
| `lisp.null LIST` | status 0 when the list is empty (an absent list is empty), 1 otherwise |
| `lisp.member VALUE LIST DST` | the tail from the first element equal to VALUE (status 1 when absent, DST empty) |
| `lisp.position VALUE LIST [OUTVAR]` | 0-based index of the first element equal to VALUE (status 1 when absent) |
| `lisp.remove VALUE LIST DST` | a copy without every element equal to VALUE; DST may be LIST |

Status: 0 ok; 1 not found (`car`, `cadr`, `last`, `null`, `member`, `position`), with the output
left empty; 2 for a bad array name, OUTVAR, index or argument count. `remove` returns 0 whether or
not VALUE was present, as in Lisp. VALUE is compared as literal text (`[ "$a" = "$b" ]`), never as
a glob or pattern.

## Files (naming rule: see AGENTS.md)

Every function is a single default file; there are no `.bash`, `.bash3` or `.zsh` variants. The
work is done by `array.*`, whose per-shell variants are already the fast ones. All files are POSIX
sh: no `local`, no arrays, no `[[ ]]`. Temporaries are prefixed `__lisp_`, so a caller's
variables cannot collide with them (lib/array and lib/version now use `local`s instead).

`first` and `rest` are aliases, not copies: the module imports `lisp.car`/`lisp.cdr` and sets
`SHLIBS_ALIAS`, so `lisp.first` and `lisp.car` are the same function.

## Representation

A list is an `array.*` array, so a native bash/zsh array can be handed to these functions, but code
that may run under `sh` must create lists with `lisp.list` or `array.declare`. Every function goes
through `array.*`; none of them touches `${a[i]}`, `a=(...)` or `${#a[@]}`.

Destinations are created or replaced: `array.clear` empties a destination before it is filled, and
`array.slice`/`array.reverse` replace it directly. `lisp.list` uses `array.clear` plus one
`array.push`; `lisp.cdr`, `cddr`, `nthcdr` and `butlast` are `array.slice`; `lisp.car`, `cadr`,
`nth`, `last` and `length` are one `array.get`/`array.length`; `lisp.null` is `array.length` plus a
status. `append`, `member`, `position` and `remove` scan with `array.get` and build with
`array.push`/`array.set`, one element at a time.

## Decisions and limits

- **`cons` prepends; it does not make a pair.** With arrays as lists there is no separate cons
  cell, so `(cons 1 '(2 3))` is `(1 2 3)` and `cdr` of that is `(2 3)`. A proper list is the only
  representation.
- **Destination last.** `cons`, `cdr`, `nthcdr`, `append`, `reverse`, `butlast`, `member` and
  `remove` take the destination last, as `array.slice` and `array.copy` do. `lisp.list DST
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
- **Performance:** a list operation is a handful of `array.*` calls (about 30 to 300 us), and the
  scan/build operations cost one `array.get`/`array.push` per element. The `sh` default copies
  elements one at a time in `array.slice`, so its budgets are higher; `test_perf` says why.

## Tests

`test/unit/lisp/*.test.sh`, one file per function, all shells. They use
`test/unit/array/_helpers.sh` for `contents` and cover the empty/absent list, destination
replacement and aliasing with the source, text that needs quoting, bad names/indices, the `sh`
default, and `shlibs.compat` where useful. Every file has a `test_perf`.
