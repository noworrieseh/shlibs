# lib/array: indexed arrays

Portable code never touches an array directly (`${a[i]}`, `a=(...)`, `a+=(...)`): it goes through
`array.*`, so the same call works in every shell. Associative arrays (key/value maps) are a separate
library, `lib/map`; do not add map functions here.

## API

Arrays are passed by name and indexed from 0 in every shell. `OUTVAR` is the name of a variable to
assign; without it the result is printed (a subshell costs about 750 us, an output variable a few).

| function | meaning |
|---|---|
| `array.declare NAME [VALUE...]` | create NAME (emptying it if it exists), with these elements |
| `array.undeclare NAME` | remove it |
| `array.clear NAME` | remove every element, keep the array |
| `array.length NAME [OUTVAR]` | number of elements (0 for an array that was never declared) |
| `array.get NAME INDEX [OUTVAR]` | element at INDEX; a negative INDEX counts from the end (`-1` is the last) |
| `array.set NAME INDEX VALUE` | store at INDEX; INDEX equal to the length appends |
| `array.push NAME VALUE...` / `array.pop NAME [OUTVAR]` | add or remove at the end |
| `array.unshift NAME VALUE...` / `array.shift NAME [OUTVAR]` | add or remove at the front |
| `array.join NAME SEP [OUTVAR]` | the elements joined with SEP |
| `array.reverse NAME` | reverse in place |
| `array.rmdups NAME` | remove duplicates in place, keeping the first of each |
| `array.randelement NAME [OUTVAR]` | a random element |
| `array.sort NAME` | sort in place, in byte order (the same in every shell and locale) |

Status: 0 ok; 1 index out of range, or `pop`/`shift`/`randelement` on an empty array (OUTVAR is left
empty); 2 bad array name, variable name or index. Elements may hold any text: spaces, newlines,
empty strings, glob characters, `$(...)`, quotes. There are no holes: `set` beyond the end fails.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `NAME` (no extension) | `sh`: dash, ksh, ... | POSIX emulation (below) |
| `NAME.bash` | bash 4.3+ | native arrays |
| `NAME.bash3` | bash 3.2 to 4.2 | one line that sources `NAME.bash`: bash 3 has native indexed arrays |
| `NAME.zsh` | zsh | native arrays, 1-based, so `get`, `set`, `shift`, `pop`, `reverse`, `rmdups`, `randelement`, `sort` are written out; for `declare`, `undeclare`, `clear`, `length`, `push`, `unshift`, `join` it sources `NAME.bash` |

All variants define the same function, `__array_NAME`.

## Representation

- **bash, bash 3, zsh:** a native array. `array.declare` just creates it, so a native array can be
  handed to `array.*` in these shells. That is a convenience, not a contract: code that may run under
  `sh` must create its arrays with `array.declare`.
- **default (POSIX):** variables `NAME__a_n` (the count) and `NAME__a_0`, `NAME__a_1`, ... (the
  elements). Index lookups are constant time. There is no `local` in POSIX sh, so the functions use
  temporaries that start with `__ar_`; callers must not use those names. Element text is only ever
  copied between variables, never put in `eval` text.

## Decisions and limits

- **Why an API at all:** POSIX has no arrays, and zsh arrays start at 1. Hiding both behind
  `array.*` is what lets one caller run everywhere.
- **No per-array aliases** (`NAME.get`): unlike maps they would add alias-ordering problems for
  little gain.
- **`sort`:** the native versions use an insertion sort (zsh uses its own `(o)` flag) with
  `LC_ALL=C` set locally, so order does not depend on the caller's locale, which is restored on
  return. The POSIX version calls `sort(1)` (one process, C locale) because `test(1)` has no string
  comparison; elements must not contain newlines there. Both are meant for short lists.
- **`randelement`:** `$RANDOM` natively; the POSIX version reads `/dev/urandom` with `od`.
- **`rmdups`** is quadratic.
- **zsh:** `${$name[@]}` inside `eval` is read as a subscript of `$name`; write `${${name}[@]}`.
  `set -A name --foo` drops a first word that starts with `-`.
- **`pop` on a sparse bash array** compacts it (indexes 0..n-2). zsh arrays are never sparse.
- **Users:** `lib/str` (`str.words` builds an `array.*` array), `lib/docopts/cmd` (sorts its output
  keys). docopt's own tables stay native; see `lib/docopts/DESIGN.md`.

## Tests

`test/unit/array/*.test.sh` (all shells; they use only `array.*` through `_helpers.sh`) and
`test/posix/array.sh`, which sources the default files and is run by `test/unit/array/posix.test.sh`
under dash, ksh, the system sh, `bash --posix` and zsh in sh emulation.
