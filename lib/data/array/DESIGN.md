<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data/array: indexed arrays

Portable code never touches an array directly (`${a[i]}`, `a=(...)`, `a+=(...)`): it goes through
`data.array.*`, so the same call works in every shell. Associative arrays (key/value maps) are a separate
library, `lib/data/map`; do not add map functions here.

## API

Arrays are passed by name and indexed from 0 in every shell. `OUTVAR` is the name of a variable to
assign; without it the result is printed (a subshell costs about 750 us, an output variable a few).

| function | meaning |
|---|---|
| `data.array.global NAME [VALUE...]` | create NAME, a global array, with these elements, so it outlives the function that makes it; status 1 if NAME is already taken, by an array or any other variable (`data.array.undeclare` it first, or `data.array.clear` to empty it). With `data.array.local` it is one of the only two functions that create an array. `data.array.declare` is its old name, kept for now (the same function) |
| `data.array.local NAME...` | inside a function, make each NAME an empty array local to that function: write `data.array.local A` where you would write `local A`, then fill it with `data.array.append`. bash (4.3+ and 3.2) and zsh: the alias `data.array.local` is `local -a`, so the shell reads it as `local -a A` in your function, a real local that is gone when it returns. ksh93: a function (`local.ksh`) that saves the old NAME in the frame shlibs.source keeps for the calling function and puts it back when that function returns: a real local too ("ksh93" below). sh: no arrays, and an emulated array is several variables one `local` cannot cover, so there the array is global: `data.array.local` creates it with `data.array.global`, or empties it when it is already an array (a function can run it on every call); it outlives the function, and functions that call each other share an array of the same name |
| `data.array.undeclare NAME...` | remove each array NAME. Status 2 for no NAME or when any NAME is not an array; then none is removed. A NAME given twice is removed once |
| `data.array.copy SRC DST` | copy SRC into a new array DST; status 1 when DST is taken (it is created with `data.array.global`), 2 when SRC is not an array |
| `data.array.concat NAME SRC...` | append the elements of each SRC to NAME, in order; NAME may also be a SRC. NAME and every SRC must be arrays (status 2 otherwise; `data.array.clear NAME` first to replace) |
| `data.array.native ARRAY OUT` | convert the data.array ARRAY into OUT, a native array of the shell, so code in a per-shell file can use `"${OUT[@]}"` directly. OUT is the caller's own native variable (`local -a OUT`, `typeset -a OUT` ...), not a data.array: it is not checked with `isarray`, only its name, and it is replaced; it may be ARRAY. bash and zsh: one assignment, `OUT=("${ARRAY[@]}")` (`native.bash`, which `native.zsh` sources). ksh93: `set -A OUT -- "${ARRAY[@]}"`, since `OUT=()` is not an array there. sh: no native arrays, so after the checks it is status 1 with OUT left alone. Status 2 for the wrong argument count, an ARRAY that is not a data.array or a bad OUT name |
| `data.array.clear NAME...` | remove every element of each NAME, keep the arrays. Every NAME must already be an array (`data.array.isarray`); all are checked first, and no NAME, a bad name or one that is not an array is status 2 with nothing cleared. One call for many arrays saves a call each (docopt's `_docopt_reset` clears 13) |
| `data.array.fill NAME [VALUE...]` | replace the elements of NAME, which must be an array (status 2 otherwise), with exactly VALUE...; the shared primitive used by `global`, `clear`, `repeat`, `slice` and `map` |
| `data.array.isarray NAME` | status 0 if NAME is an array, an empty one included; 1 if not (unset, an ordinary variable, a map); 2 bad name. Native: an indexed array made by `data.array.declare` or by the shell (global or local to a caller): `${NAME@a}` in bash 5, `${(tP)1}` in zsh, in bash 4.4 `${NAME@a}` when it shows `a` and `declare -p` in a subshell otherwise (4.4 loses the flags of an empty array, so only that case forks), `compgen -A arrayvar -X '!NAME'` in bash 3.2 (about 42 us, no fork and no maps to exclude), `declare -p` in a subshell in bash 4.0 to 4.3 (about 850 us: no `@a`, and compgen would also list maps). ksh93 `${@NAME}` (its attributes; `typeset +p` for an empty array, which shows none there). Default: `NAME__a_n` is set |
| `data.array.length NAME [OUTVAR]` | number of elements |
| `data.array.get NAME INDEX [OUTVAR]` | element at INDEX; a negative INDEX counts from the end (`-1` is the last) |
| `data.array.set NAME INDEX VALUE` | store at INDEX; INDEX equal to the length appends |
| `data.array.get_fast NAME INDEX [OUTVAR]` / `data.array.set_fast NAME INDEX VALUE` | `get` and `set` without their checks, for hot paths whose arguments the caller's own code made: INDEX from 0 to the length - 1 (`set_fast`: to the length, which appends), no negative INDEX; `get_fast` past the end gives an empty string with status 0. Nothing is checked: in bash an OUTVAR such as `x[$(cmd)]`, or an INDEX that is not a number, would run a command, so never pass outside text. bash (3.2 on): one `eval`; zsh: `${(P)1}`, the subscript INDEX + 1, or INDEX under `ksh_arrays` (tested with `[[ -o ]]`, cheaper than `emulate -L`); the portable default (sh) is `get`/`set` themselves (`SHLIBS_ALIAS`). Measured on macOS, us per call: get 45 → 14 (bash 5.3), 34 → 11 (zsh), 56 → 24 (bash 3.2); set 30 → 9, 20 → 9, 39 → 21. Used by lib/json/_store and lib/docopt/parse (every INDEX there is a number the parser made; about a quarter off a parse in bash and zsh) |
| `data.array.append NAME VALUE...` | add VALUE... to the end of NAME, in the order given |
| `data.array.push NAME VALUE...` / `data.array.pop NAME [OUTVAR]` | the stack pair: push VALUE... onto the front of NAME one at a time (the last VALUE is element 0, the top), and pop element 0 into OUTVAR or print it. `pop` is `shift` (`SHLIBS_ALIAS`); `push` reverses its VALUEs and prepends them in one assignment |
| `data.array.unshift NAME VALUE...` / `data.array.shift NAME [OUTVAR]` | add VALUE... at the front in the order given (the first VALUE is element 0), or remove element 0 — the same removal as `pop` |
| `data.array.insert_at NAME INDEX VALUE...` | insert the VALUEs, in order, before the element at INDEX; the later elements move up. INDEX equal to the length appends, a negative INDEX counts from the end (-1: before the last, as Python's `list.insert`); no VALUE changes nothing. Status 1 for an INDEX past the length or before the start (array unchanged). bash and zsh rebuild the array from two slices and the VALUEs in one assignment; the default copies each later element up, so it costs the most near the front |
| `data.array.remove_at NAME INDEX [OUTVAR]` | remove the element at INDEX (negative counts from the end) into OUTVAR, or print it; the later elements move down one. Status 1 for an INDEX out of range (OUTVAR emptied, array unchanged). bash and zsh rebuild the array from two slices in one assignment; the default copies each later element down one variable, so it costs the most near the front |
| `data.array.join NAME SEP [OUTVAR]` | the elements joined with SEP |
| `data.array.print [--pretty] NAME [OUTVAR]` | the value of each element, one per line (an empty array prints nothing); with `--pretty`, NAME as text for a person to read: `NAME = [`, one `INDEX = VALUE` line per element, `]`, and `NAME = []` when empty (see "Print"). Status 2 for a NAME that is not an array, a bad OUTVAR or the wrong argument count |
| `data.array.eq A B` | status 0 when arrays A and B have the same length and the same elements in the same order, 1 when they do not, 2 for a bad name or a NAME that is not an array |
| `data.array.reverse NAME` | reverse in place |
| `data.array.rmdups NAME` | remove duplicates in place, keeping the first of each |
| `data.array.randelement NAME [OUTVAR]` | a random element |
| `data.array.sort NAME` | sort in place, in byte order (the same in every shell and locale) |
| `data.array.repeat NAME COUNT VALUE` | NAME (an array, replaced) holds COUNT copies of VALUE; COUNT is digits only (leading zeros allowed), and one of 10 digits or more is status 2 |
| `data.array.slice SRC START LEN DST` | the elements of SRC from START, LEN of them, into DST (an array, replaced; may be SRC). START and LEN as in `str.sub` and `${a[@]:START:LEN}`: negative START from the end, empty LEN to the end, negative LEN stops before the end, out-of-range clamped. The positions are worked out in the default file; `slice.bash` recomputes them with one arithmetic command each and uses `${SRC[@]:START:LEN}`. zsh slices from 0 too, and gets `()` for an empty slice because `"${unset[@]}"` gives one empty word there |
| `data.array.map NAME FUNC [VALUE...]` | NAME (an array, replaced) holds FUNC applied to each VALUE, in order. FUNC is called as `FUNC VALUE OUTVAR`, the library's OUTVAR convention, and may be a public dotted name (`m.abs` is called as `__m_abs`: an alias is not expanded when the name comes from a variable) or any function. Status 1 when FUNC fails for a VALUE (NAME is left alone), 2 for a bad NAME or FUNC. To map an array, pass its elements. bash and zsh build a local array and assign it once; the default fills a working array named after NAME first, so a FUNC that maps into another array is safe |
| `data.array.iter NAME ITER` | start a cursor in the variable ITER over the array NAME (see "Cursors"); status 2 for a NAME that is not an array, a bad ITER, or ITER equal to NAME. Calling it again on the same ITER starts over. One file for every shell |
| `data.array.next ITER INDEXVAR VALVAR` | the index and value of the next element, in the current shell (no subshell), so `data.array.iter A it; while data.array.next it i v; do ...; done` can set variables and `break`. Status 0 got one; 1 no more (the cursor is dropped, INDEXVAR and VALVAR are left alone); 2 bad name or argument count, ITER given again as INDEXVAR or VALVAR (the result would replace the cursor), no such cursor, or the array was undeclared since `iter`. The array is read live (see "Cursors") |
| `data.array.iterfree ITER` | drop a cursor left behind by `break`; harmless when it is already gone; one file for every shell |
| `data.array.each [--index] NAME FUNC [ARG...]` / `data.array.each [--index] NAME <<'EOF'` | call `FUNC ARG... VALUE` for each element in index order, in the current shell, or run the shell code of a here-document (the body) for each, with `$1` the value; `--index` adds the index after the value (`FUNC ARG... VALUE INDEX`, the body's `$2`), so the value never moves (see "Each"); FUNC may be a public dotted name or any function or command, a library function such as `str.len` included. A non-zero status from FUNC or the body stops the loop and is returned; in the body `continue` goes on, `break` stops with status 0 and `return N` with N. No `local` in the body (declare its variables in the caller). Status 0 every element handled (an empty array included) or a `break`; 2 for no NAME, a NAME that is not an array, a FUNC that is not a name of letters, digits, `_` and dots or is not a function or command, a body that is missing (standard input a terminal), empty, has a line starting with `local` or does not parse, or an array undeclared during the walk; otherwise FUNC's or the body's own status. One file for every shell |

Status: 0 ok; 1 name taken (`declare`, `copy`'s DST), index out of range (`get`, `remove_at`, `insert_at`), or `pop`/`shift`/`randelement` on an empty array (OUTVAR is left
empty); 2 bad array name, variable name or index, or a NAME that is not an array.

**Every function that reads or changes an array checks `data.array.isarray` first**, as every `data.map.*`
function checks `data.map.ismap`: `length`, `get`, `set`, `append`, `push`, `pop` (through `shift`), `shift`, `unshift`, `insert_at`,
`remove_at`, `join`, `reverse`, `rmdups`, `randelement`, `sort`, `undeclare`, `clear`, `fill`, `repeat`,
`map`, `concat` (NAME and each SRC), the SRC of `copy` and both arrays of `slice` and the ARRAY of `native` (its OUT is a native variable). A scalar, a map or an unset name is refused with status 2; nothing is
changed or printed and OUTVAR is left alone. **Only `global` (`declare`) and `local` create arrays** (and `copy`, which makes DST with `global`).
Everything else, here and in every other module (`str.split`, `fs.file.glob`, `data.bytes.fromhex`, ...),
needs an array the caller already made, so a function never creates a global behind its caller's back:
declare the result with `data.array.local` in the function that uses it.
`get_fast` and `set_fast` check nothing. Before, each function only validated the name, and what a
non-array did depended on the shell: `get s 0` on `s=hello` gave `hello` in bash, `h` (a character) in
zsh and status 1 in sh; `append` onto a scalar turned it into an array in bash and zsh and left it alone in
sh; `get` on a map read its key `0` in bash 5; `length`, `get`, `append`, `concat` and `slice` silently
treated or created an unset name as an empty array, which hid typos. The check costs one `isarray` call
instead of one `is.varname` call (measured 7-23 us for `isarray` in the four test shells; bash
4.0-4.3 fork on every check and 4.4 for an empty array or a non-array, see its row); hot paths use
`get_fast`/`set_fast`. Elements may hold any text: spaces, newlines,
empty strings, glob characters, `$(...)`, quotes. There are no holes: `set` beyond the end fails.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `NAME` (no extension) | `dash`: dash and bash in POSIX mode | POSIX emulation (below) |
| `NAME.bash` | bash 4.3+ | native arrays |
| `NAME.zsh` | zsh | native arrays, 1-based, so `get`, `set`, `shift`, `push`, `reverse`, `rmdups`, `randelement`, `sort` are written out; for `append`, `declare`, `undeclare`, `clear`, `length`, `unshift`, `join` it sources `NAME.bash`; `concat` sources `NAME` and sets `noksharrays` locally |
| `_int` | every shell (internal) | `__data_array_int VALUE OUTVAR`: an index, count or slice position read as a decimal integer (see "Indexes and counts") |

`pop` has one file for every shell: it is `shift` (`SHLIBS_ALIAS`), so there is no `pop.bash` or `pop.zsh`. `push.zsh` is written out rather than sourcing `push.bash`: it sets `ksh_arrays` locally for the 0-based reverse loop and restores the caller's options on return.

All variants define the same function, `__data_array_NAME`, except `pop`, whose alias is
`__data_array_shift`.

## ksh93

ksh93 (through shlibs.source: lib/shlibs/DESIGN.md, "ksh") has its own `NAME.ksh` for every module but
`declare`, `pop`, `iter`, `iterfree`, `each` and `_int`, which work as they are. An array is reached by
name with `eval` (about 3 us; `typeset -n` costs the same, but in a POSIX function it is a global that a
nested call would point elsewhere). The functions that call nothing back keep their working values in
globals with a prefix of their own (`__dag_i`, `__daf_n` ...), so they pay for no frame. What differs from
bash:

- **`NAME=()` is not an empty array** in ksh93 but an empty compound variable (`typeset -C`), which
  `isarray` refuses. An array is emptied with `unset NAME; typeset -a NAME`, and every assignment of a list
  that can be empty is guarded (`fill`, `shift`, `remove_at`, `slice`, `map`, `str.words`).
- **`NAME+=()` with nothing in the parentheses**, run in a function, left NAME no longer an array
  (ksh93u+): `append` and `concat` skip an empty list.
- **The type test.** `${@NAME}` gives a variable's attributes without a command substitution (`typeset -a`,
  about 5 us), but an indexed array with no elements has none there; then `typeset +p NAME` settles it (a
  builtin in `$(...)`, no fork, about 15 us).
- **`data.array.local`** cannot be the alias `local -a`: ksh93 has no `local`. shlibs.source gives a frame
  to every function with a `data.array.local` or `data.map.local` line, as to one with a `local` line, and
  `local.ksh`, which has no frame of its own, pushes onto that frame the name and `typeset -p NAME` (an entry
  marked `p`); `__shlibs_kleave` unsets NAME and evals that text when the function returns. About 25 us a
  name. Outside such a function (at the top level, or in a function the loader did not read) it makes a
  global.
- `sort` is `set -s`, the shell's own sort of the positional parameters, under a local `LC_ALL=C` (byte
  order); `rmdups` keeps the elements it has seen in an associative array.

Measured on macOS (ksh93u+, a busy machine), us per call: `get` 11, `append` 7, `data.array.local` and an
`append` in a function 47.

## Indexes, counts and arguments

An INDEX (`get`, `set`, `insert_at`, `remove_at`), a START or LEN (`slice`) and a COUNT (`repeat`) are
read as decimal integers in every shell, by `__data_array_int` (`_int`, one POSIX file):

- an optional `+` or `-`, then ASCII digits (spelled out, not `[0-9]`); anything else is status 2;
- leading zeros are dropped: `08` is 8 and `010` is 10 (bash's arithmetic would read `010` as octal
  8 and fail on `08` with "value too great for base", aborting the caller's command);
- `-0` is 0 (the default once built the variable name `NAME__a_-0` from it and returned the text `-0`);
- a number of more than 9 digits is clamped to 999999999 or -999999999, past either end of any array,
  so an index is out of range (status 1) and a slice is clamped as usual; `repeat` refuses such a COUNT
  (status 2). The number never reaches shell arithmetic: a 20-digit index used to end a dash script with
  "Illegal number" and give bash and zsh errors with status 0 or 1.

The index functions take a canonical index (0 to 99 without leading zeros, -1 to -9) without calling
the helper, so the common call costs nothing extra; any other index costs one call.

Every function checks its argument count first: too few or too many arguments is status 2 and nothing
is changed (`get A 0 v extra`, `set A 0` with no VALUE, `join A` with no SEP, `length A v extra`). A
function with `VALUE...` (`append`, `push`, `unshift`, `insert_at`, `fill`, `global`) accepts none: `push A` does
nothing. `get_fast` and `set_fast` check nothing.

## Representation

- **bash, bash 3, zsh:** a native data.array. `data.array.declare` just creates it, so a native array can be
  handed to `data.array.*` in these shells. That is a convenience, not a contract: code that may run under
  `dash` must create its arrays with `data.array.declare`.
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
  `local a; data.array.declare a` fails: use `data.array.local a`). The default tests `${NAME+x}` and
  `${NAME__a_n+x}`, so it misses a variable declared without a value. Code that resets a working
  array on every call (docopt) creates it once at load with `data.array.global` and empties it with
  `data.array.clear`. Internally the default's `global`, `clear`, `undeclare`, `repeat`, `slice` and
  `map` use the public `data.array.fill`; `global` sets `NAME__a_n` first so the array exists for it. It was a private helper in `global` until the cross-module use made it public.

- **Why an API at all:** POSIX has no arrays, and zsh arrays start at 1. Hiding both behind
  `data.array.*` is what lets one caller run everywhere.
- **`push`/`pop` are a stack:** the top is element 0. `push NAME a b c` pushes a, then b, then c,
  so the array starts with `c b a` and `pop` returns c first. `pop` is `shift` under another name;
  `unshift` remains for putting several values at the front in the order given. The old
  end-of-array operations are `append` (add values in order) and `remove_at NAME -1` (take the last
  element). Callers that needed the old order were moved to those names when the stack semantics
  were introduced, so this was a breaking change to `push`/`pop`, not to the arrays they build.
  One `push a x` on a growing array measured 132/190/88/1117 us in bash 5, bash 3.2, zsh and dash
  (500 calls, best of 3); the dash default shifts every existing element up, so it is linear in the
  length. `append` measured 22-48 us in the same four shells: adding at the end is constant time.
- **`concat` appends**, so use `clear` first to replace; NAME must be an array, and NAME may be one of the sources (the elements are duplicated). A source that is not an
  array is an error, like `copy`'s SRC, so a typo is not silently treated as an empty array; every source
  is checked before anything is copied, in every shell, so a bad one leaves NAME as it was.
- **Measured hot paths:** `slice` went from 121/143/107 us to 93/136/74 us in bash 5, bash 3.2 and
  zsh by dropping the range helper call and using one arithmetic command for each range; `isarray`
  in bash 3.2 went from 873 us to 42 us with `compgen`. `concat` costs about 190/249/101/54 us in
  bash 5, bash 3.2, zsh and dash for two sources of two elements (the dash default took 1017 us while it
  called `get` and `append` for every element).
- **The portable `slice` and `concat` copy one element per assignment.** Each element goes from SRC to DST with
  one `eval "dst__a_j=\$src__a_i"`: no argument list and no function call. The first versions built a
  `slice` with `set -- "$@" x`, which copies the whole list at every step, so the cost grew with the
  square of the length: 2048, 4096, 8192 and 16384 elements took 0.12, 0.46, 1.8 and 7.4 s in dash
  (16384 is one TLS record), against about 0.3 s for 8192 now. `concat` went the same way, through a `get`
  and an `append` per element. With DST the same array as SRC the elements move down in place (a forward
  copy never overwrites one it has not read yet); either way only DST's elements past the new end are
  unset. `test_perf_long` in slice.test.sh and concat.test.sh guard the growth. An array's size also
  slows everything else in dash, because every element is a variable (SHELLS.md, "Byte arrays and
  maps in sh").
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
- **Users:** `lib/str` (`str.words` builds an `data.array.*` array), `lib/cmd/docopts` (sorts its output
  keys) and `lib/docopt/parse` (all its tables).

## Cursors (`data.array.iter`, `next`, `iterfree`)

`data.array.iter A it` then `while data.array.next it i v; do ...; done` walks an array in order, giving
each index and element intact (spaces, newlines, empty strings, glob characters, `$(...)`), in the
current shell. The counterpart for maps is in `lib/data/map/DESIGN.md` ("Cursors"); the calls match
except that `next` gives an INDEX where the map's gives a KEY.

**The cursor is one variable**, `ITER="NAME POS"`: the array's name and the index of the next element.
Nothing is copied, so `iter` and `iterfree` are one file for every shell; only `next` has variants,
because it reads the array: the default reads `NAME__a_n` and `NAME__a_POS` (sh), `next.bash` (3.2 on, so
no namerefs) reads the native array with one `eval`, `next.zsh` with `${(P)...}` and the subscript POS + 1
under `noksharrays`. The array's name is a valid identifier, so the text splits safely on the space.

**The array is read live, not snapshotted** (unlike the map's cursor, which has to copy the keys of a
native map to walk them by position): the length is looked at on every call. So an element appended
during the walk is visited, and an element removed or inserted before the cursor shifts the later ones
(position 1 is whatever is at 1 now, as with a list iterator elsewhere). A value changed before its
turn is read as it is then. Take a `data.array.copy` first to walk a fixed set. `next` returns 1 at the
end and drops the cursor; `data.array.isarray` is asked only then, to tell the end from an array that was
undeclared (status 2), so the common call does no check. After a `break`, `iterfree` drops the cursor.
Two cursors over one array are independent, so loops nest.

Figures from `test/run.sh -v data.array.iter data.array.next data.array.iterfree`, us per call (`next`
on a 1000-element array; the last column is `iter` + `iterfree`):

| shell | `iter` | `next` | `iter` + `iterfree` |
|---|---|---|---|
| bash 5.3 | 43 | 59 | 59 |
| bash 3.2 | 59 | 49 | 66 |
| zsh 5.9 | 35 | 38 | 49 |
| `dash` ( default) | 15 | 45 | 26 |

`iter` is one `data.array.isarray` call (bash 4.0 to 4.3 fork for it, see its row), once per walk.

## Each (`data.array.each`)

`data.array.each [--index] A FUNC [ARG...]` is the loop `iter` / `next` / `iterfree` written once: it
calls `FUNC ARG... VALUE` for every element, or `FUNC ARG... VALUE INDEX` with `--index`, so a caller
that does not need `break` or a loop of its own writes a function instead, or passes one it already has.

```sh
show() { printf '%s: %s\n' "$1" "$2"; }
data.array.each A show item            # show item a, show item b, ...
data.array.each A str.len              # prints each element's length
data.array.each --index A show         # show a 0, show b 1, ...
```

- **The call shape** follows `fs.file.each FILE FUNC [ARG...]` (`FUNC ARG... LINE`) and `io.each`: the
  caller's ARGs first, then the item. The item is the value; `--index` adds the index **after** it, so
  the value is in the same place whether or not the index is asked for (the body's `$1`, either way),
  and a function that takes a value first and an output variable or other arguments after it is not
  passed something in between. It used to be the pair `next` gives, INDEX then VALUE, but no caller in
  lib used the index (cmd.wget, cmd.curl and docopt's cli all took the value), and that order kept
  library functions such as `str.len VALUE [OUTVAR]` from being passed as FUNC. `--index` is the only
  option, and only as the first argument; anywhere else it is an ordinary word (a FUNC or an ARG).
- **FUNC** is resolved by `data.array.map`'s helper `__data_array_map_func`, as `io.each` does: a dotted
  public name such as `a.b.c` is called as `__a_b_c` (an alias is not expanded when a name is called from
  a variable), any other name as it is. A name that does not exist as a function or command is status 2
  before any element is visited (`type`, one builtin call), so an empty array still reports the typo.
- **Status.** FUNC's own non-zero status stops the loop and is the result, as in `fs.file.each` (`io.each`
  returns a fixed 4 instead, because its reader has statuses of its own). The cost is that a FUNC
  returning 2 cannot be told from a usage error: use another status, or keep the reason in a variable.
  All the checks happen before the first call, so status 2 with no element handled is always usage.
  An array undeclared by FUNC during the walk ends it with status 2.
- **Semantics** are `next`'s: the array is read live (an element appended during the walk is visited, one
  removed before the cursor shifts the later ones), `data.array.copy` first for a fixed set.
- **Built on the public cursor, one file for every shell.** The cursor is a `local` of `each`, one
  variable `"NAME POS"`, so nested walks (FUNC calls `data.array.each` again, even on the same array) do
  not meet, and nothing is left behind however the call ends (`next` drops the cursor at the end,
  `iterfree` on the other ways out, but not after `next` ran out: see "The body" below). A native
  `each.bash` that skips the `next` call per element is possible, but has not been measured to be worth
  a second file (AGENTS.md).

Figures from `test/run.sh -v data.array.each`: one call over 10 elements with `true` as FUNC is 871 us in
bash 5.3, 861 in bash 3.2, 546 in zsh and 619 in dash, 55 to 85 us an element (`next`'s cost, above, plus
the call).

### The body (`data.array.each NAME <<'EOF'`)

With NAME as its only argument (after `--index`, if given), `each` reads the loop body from standard
input, a here-document, and runs it for each element: the inline form of a FUNC, for a loop that does
not deserve a function of its own, and for calls that need arguments after the value (`str.len "$1"
n`), which a FUNC would need a wrapper for. `$1` is the value, and `$2` the index with `--index`.

```sh
count_apples() {
    local n=0                          # the body's variables are the caller's
    data.array.each "$1" <<'EOF'
        if [ "$1" = apple ]; then n=$((n + 1)); fi
EOF
    echo "$n"
}
```

- **The trigger** is the argument count: one argument was a usage error (status 2) before, so no call
  that worked changes meaning. The test harness runs with standard input `/dev/null`, where a missing
  body reads as an empty one.
- **How it runs.** The body is read once (`read -r`, line by line, in every shell), then for each
  element `set -- VALUE [INDEX]; eval "$body"` inside `each`, in the same loop as FUNC (one or two
  `[ -n ]` an element tell the forms apart). Only the body is evaluated: the value arrives as `$1` (and
  the index as `$2`), intact.
  Being parsed where it runs, the body can call public dotted names (their aliases) with any arguments.
  A function defined once from the body would be parsed once, but function names are global, so a body
  that runs `each` with a body of its own would replace the outer one; per-element `eval` keeps each
  call's body in its own local.
- **Status** is FUNC's rule: the body's status (its last command's) stops the walk when non-zero. A test
  is written with `if`, not `&&`: `[ "$1" = x ] && ...` is status 1 for every other element and would
  stop at the first. The body controls the walk itself with `continue`, `break` (status 0) and
  `return N` (status N, straight out of `each`; the cursor is a local, so skipping `iterfree` leaves
  nothing behind).
- **No `local` in the body.** The body runs inside `each`, so its `local` would belong to `each`: in bash,
  zsh and dash it would last the whole walk (a bare `local x` keeps the last element's value), and in
  ksh93 it would be a global, because the loader rewrites only the `local` lines of the files it reads
  and leaves here-document text alone (lib/shlibs/DESIGN.md, "ksh"). Declare what the body uses in the
  calling function, as above. A body line that starts with `local` is refused with status 2 before
  anything runs; a `local` later in a line (`if ...; then local x; fi`) is not seen.
- **Checks before the walk**, all status 2 with nothing run: NAME not an array, then the body is read by
  `data.heredoc --code` (lib/data/DESIGN.md): standard input a terminal (no here-document: `each` does
  not wait for typed input); an empty body (`data.heredoc`'s status 1, a usage error here); a `local`
  line; a body that does not parse. The parse check is the one subshell, a call and not an element, and
  **a documented exception to GUIDE.md's rule against subshells**: an `eval` that does not parse ends a
  dash (and POSIX bash) script, `eval` being a special builtin, so `data.heredoc` parses the body in a
  subshell as the body of a throwaway function, never run, and only its status is seen.
- **The end of the walk.** After the loop, `__dae_rc` holds `next`'s last status: 1 when the cursor ran
  out, 2 when the array is gone, and now 0 when the body ran `break`. `each` frees the cursor for 0 and 2
  but not for 1: `next` has already unset it, and in bash an unset from another function (`iterfree`)
  then reaches the caller's variable of the same name, which for a body's nested `each` is the outer
  walk's cursor (freeing it there stopped the outer walk after its first element, with status 2;
  `test_body_nested_on_the_same_array` and the FUNC nesting tests catch it).
- **Limits, documented in the file:** quote the delimiter (`<<'EOF'`; unquoted, `$1` and `$2` are the
  caller's, expanded once when `each` is called, and nothing can tell); the body sees `each`'s own
  `__dae_*` variables (do not use those names); the here-document is standard input for the whole call,
  so the body cannot read the caller's. ksh93's `eval` parses the whole body before running any of it,
  so an import inside the body would come too late there; imports belong at the top of the file anyway.

Figures from `test/run.sh -v data.array.each` for the body form (`:` as the body): one call over 10
elements is 1605 us in bash 5.3, 1725 in bash 3.2, 1292 in zsh, 1064 in dash and 474 in ksh93, 450 to 850
us more than the FUNC form; most of that is the parse check's subshell, once a call, so a long array pays
it once. `data.map.each` reads its body the same way, with the public `data.heredoc --code`.

## Print (`data.array.print`)

Without an option it prints just the values, one per line, the text a loop or a pipe wants:

```
apple
banana
```

With `--pretty` it is the counterpart of `data.map.print`, with the same layout and rules, so a dump of either
kind reads the same way (`[ ]` where the map has `{ }`, the index where the map has the key):

```
A = [
    0 = apple
    1 = banana
    2 = a
        two lines
]
```

Decisions:

- **Plain by default, `--pretty` for the dump.** The common need is the elements themselves, so that is what
  a bare call gives; the name, the brackets and the indexes are the display layout, asked for. `--pretty` is
  the only option and only as the first argument, as `--index` is for `each`. The plain form is
  `data.array.join` with a newline separator, so it is native in bash and zsh and costs one call.
- **An empty array is no text** in the plain form: nothing is printed, not even a newline (join's empty
  string would print a blank line, which is not what a loop over the lines expects), and OUTVAR is set to
  the empty string. `--pretty` prints `NAME = []`, so a dump still shows that the array exists.
  An empty element is an empty line, so the plain form cannot tell one empty element from an empty array
  in OUTVAR; use `data.array.length` for that.
- **For reading, not parsing.** Elements are shown as they are: no quoting, no escaping, in both forms. An
  element that contains a newline continues on the next line (plain) or is indented under the start of its
  value (`--pretty`), so it is not mistaken for several in the dump. A program that needs the elements back
  uses `data.array.each` (and `str.quote` for text a shell will read again).
- **`--pretty` right-aligns the indexes** to the width of the last one (` 9` above `10`), so every value
  starts in one column and a continuation line has one fixed indent (7 characters and the width of the last
  index; the map has to measure each key in characters because keys differ in length, an index is ASCII
  digits). The index is shown, because it is what a caller debugging an off-by-one wants to see.
- **One file for every shell.** The plain form needs only `join`; `--pretty` needs `length` and `get_fast`,
  whose indexes it makes itself (native in bash and zsh, `get` in sh), so there is no `print.bash` or
  `print.zsh` until a measurement says one is worth the second file (AGENTS.md). The `--pretty` text is built
  in one variable and printed once.

## Tests

`test/unit/data/array/*.test.sh` (all shells, `iter`/`next` and `each` included (each: ARG order, VALUE first and `--index` after it, a library function as FUNC, a stop status, nested walks on one array, awkward elements and ARGs; the body form, with and without `--index`: order, awkward elements, status, continue/break/return, caller state, a nested body walk, the local, syntax and empty-body refusals): awkward elements, an append and a remove during the walk, nested cursors, an array undeclared mid-walk, `ksh_arrays` in zsh; they use only `data.array.*` through `_helpers.sh`). The `dash` shell
in `test/shells.conf` runs `/bin/dash` against the default files; all of them pass, with the documented
`data.array.local` global-instead-of-local case skipped there.
