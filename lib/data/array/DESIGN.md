# lib/data/array: indexed arrays

Portable code never touches an array directly (`${a[i]}`, `a=(...)`, `a+=(...)`): it goes through
`data.array.*`, so the same call works in every shell. Associative arrays (key/value maps) are a separate
library, `lib/data/map`; do not add map functions here.

## API

Arrays are passed by name and indexed from 0 in every shell. `OUTVAR` is the name of a variable to
assign; without it the result is printed (a subshell costs about 750 us, an output variable a few).

| function | meaning |
|---|---|
| `data.array.global NAME [VALUE...]` | create NAME, a global array, with these elements, so it outlives the function that makes it; status 1 if NAME is already taken, by an array or any other variable (`data.array.undeclare` it first, or `data.array.clear` to empty it). `data.array.declare` is its old name, kept for now (the same function) |
| `data.array.local NAME...` | inside a function, make each NAME an empty array local to that function: write `data.array.local A` where you would write `local A`, then fill it with `data.array.push`. bash (4.3+ and 3.2) and zsh: the alias `data.array.local` is `local -a`, so the shell reads it as `local -a A` in your function, a real local that is gone when it returns. sh: no arrays, and an emulated array is several variables one `local` cannot cover, so there the array is global: `data.array.local` creates it with `data.array.global`, or empties it when it is already an array (a function can run it on every call); it outlives the function, and functions that call each other share an array of the same name |
| `data.array.undeclare NAME` | remove it |
| `data.array.copy SRC DST` | copy SRC into a new array DST; status 1 when SRC is not an array or DST is taken (it is created with `data.array.global`) |
| `data.array.clear NAME` | remove every element, keep the array; an absent NAME becomes an empty array, so this is the way to (re)initialise a working array that may already exist |
| `data.array.fill NAME [VALUE...]` | create or replace NAME with exactly VALUE... (no "already taken" check); the shared primitive used by `clear`, `undeclare`, `repeat`, `slice` and `map` |
| `data.array.isarray NAME` | status 0 if NAME is an array, an empty one included; 1 if not (unset, an ordinary variable, a map); 2 bad name. Native: an indexed array made by `data.array.declare` or by the shell (global or local to a caller): `${NAME@a}` in bash 5, `${(tP)1}` in zsh, in bash 4.4 `${NAME@a}` when it shows `a` and `declare -p` in a subshell otherwise (4.4 loses the flags of an empty array, so only that case forks), `declare -p` in a subshell in bash 3.2 to 4.3 (about 850 us: no `@a`). Default: `NAME__a_n` is set |
| `data.array.length NAME [OUTVAR]` | number of elements (0 for an array that was never declared) |
| `data.array.get NAME INDEX [OUTVAR]` | element at INDEX; a negative INDEX counts from the end (`-1` is the last) |
| `data.array.set NAME INDEX VALUE` | store at INDEX; INDEX equal to the length appends |
| `data.array.push NAME VALUE...` / `data.array.pop NAME [OUTVAR]` | add or remove at the end |
| `data.array.unshift NAME VALUE...` / `data.array.shift NAME [OUTVAR]` | add or remove at the front |
| `data.array.join NAME SEP [OUTVAR]` | the elements joined with SEP |
| `data.array.reverse NAME` | reverse in place |
| `data.array.rmdups NAME` | remove duplicates in place, keeping the first of each |
| `data.array.randelement NAME [OUTVAR]` | a random element |
| `data.array.sort NAME` | sort in place, in byte order (the same in every shell and locale) |
| `data.array.repeat NAME COUNT VALUE` | NAME (created or replaced) holds COUNT copies of VALUE |
| `data.array.slice SRC START LEN DST` | the elements of SRC from START, LEN of them, into DST (created or replaced; may be SRC). START and LEN as in `str.sub` and `${a[@]:START:LEN}`: negative START from the end, empty LEN to the end, negative LEN stops before the end, out-of-range clamped. The positions are worked out in the default file, which `slice.bash` sources; zsh slices from 0 too, and gets `()` for an empty slice because `"${unset[@]}"` gives one empty word there |
| `data.array.map NAME FUNC [VALUE...]` | NAME (created or replaced) holds FUNC applied to each VALUE, in order. FUNC is called as `FUNC VALUE OUTVAR`, the library's OUTVAR convention, and may be a public dotted name (`math.int64hex` is called as `__math_int64hex`: an alias is not expanded when the name comes from a variable) or any function. Status 1 when FUNC fails for a VALUE (NAME is left alone), 2 for a bad NAME or FUNC. To map an array, pass its elements. bash and zsh build a local array and assign it once; the default fills a working array named after NAME first, so a FUNC that maps into another array is safe |

Status: 0 ok; 1 name taken (`declare`, `copy`'s DST), no such array (`copy`'s SRC), index out of range, or `pop`/`shift`/`randelement` on an empty array (OUTVAR is left
empty); 2 bad array name, variable name or index. Elements may hold any text: spaces, newlines,
empty strings, glob characters, `$(...)`, quotes. There are no holes: `set` beyond the end fails.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `NAME` (no extension) | `sh`: `/bin/sh` (bash in POSIX mode) today, dash and ksh later | POSIX emulation (below) |
| `NAME.bash` | bash 4.3+ | native arrays |
| `NAME.zsh` | zsh | native arrays, 1-based, so `get`, `set`, `shift`, `pop`, `reverse`, `rmdups`, `randelement`, `sort` are written out; for `declare`, `undeclare`, `clear`, `length`, `push`, `unshift`, `join` it sources `NAME.bash` |

All variants define the same function, `__data_array_NAME`.

## Representation

- **bash, bash 3, zsh:** a native data.array. `data.array.declare` just creates it, so a native array can be
  handed to `data.array.*` in these shells. That is a convenience, not a contract: code that may run under
  `sh` must create its arrays with `data.array.declare`.
- **default (POSIX):** variables `NAME__a_n` (the count) and `NAME__a_0`, `NAME__a_1`, ... (the
  elements). Index lookups are constant time. Working values are `local`s, each function's with a
  prefix of its own (`__arg_` in get, `__arf_` in `fill` ...), so nothing is left behind and a
  local cannot hide a variable a caller names; helpers return through caller-named variables
  (`__data_array_slice_range LENGTH START LEN STARTVAR LENVAR`). Element text is only ever copied between
  variables, never put in `eval` text.

## Decisions and limits

- **`global` refuses a taken name**, like `data.map.global`, so a typo or a second declaration cannot
  silently wipe someone else's data. The native version asks `typeset -p NAME`, which sees every kind
  of variable, even one declared without a value or `local` to a calling function (so
  `local a; data.array.declare a` fails: use `data.array.clear a`). The default tests `${NAME+x}` and
  `${NAME__a_n+x}`, so it misses a variable declared without a value. Code that resets a working
  array on every call (docopt) uses `data.array.clear`. Internally the default's `global`, `clear`,
  `undeclare`, `repeat`, `slice` and `map` use the public `data.array.fill`, which creates or replaces
  without the check. It was a private helper in `global` until the cross-module use made it public.

- **Why an API at all:** POSIX has no arrays, and zsh arrays start at 1. Hiding both behind
  `data.array.*` is what lets one caller run everywhere.
- **No per-array aliases** (`NAME.get`): like maps (which dropped theirs), they would add alias-ordering problems for
  little gain.
- **`sort`:** the native versions use an insertion sort (zsh uses its own `(o)` flag) with
  `LC_ALL=C` set locally, so order does not depend on the caller's locale, which is restored on
  return. The POSIX version calls `sort(1)` (one process, C locale) because `test(1)` has no string
  comparison; elements must not contain newlines there. Both are meant for short lists.
- **`randelement`:** `$RANDOM` natively; the POSIX version draws two 15-bit numbers from `rand.rand` (no process; it used to fork `od | tr` on `/dev/urandom` per call). Where `rand.rand` emulates `$RANDOM`, its state lives in the shell, so the print form `x=$(data.array.randelement a)` repeats itself: use OUTVAR.
- **`rmdups`** is quadratic.
- **zsh:** `${$name[@]}` inside `eval` is read as a subscript of `$name`; write `${${name}[@]}`.
  `set -A name --foo` drops a first word that starts with `-`.
- **`pop` on a sparse bash array** compacts it (indexes 0..n-2). zsh arrays are never sparse.
- **Users:** `lib/str` (`str.words` builds an `data.array.*` array), `lib/docopt/cmd` (sorts its output
  keys) and `lib/docopt/parse` (all its tables).

## Tests

`test/unit/data/array/*.test.sh` (all shells; they use only `data.array.*` through `_helpers.sh`). The `sh` shell
in `test/shells.conf` runs them against the default files.
