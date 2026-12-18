<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data/map: associative arrays (key/value maps)

Code that needs a map uses `data.map.*` so it runs in every shell. Indexed arrays are `lib/data/array`.

## API

`OUTVAR` is the name of a variable to assign; without it the result is printed. `data.map.keys` and
`data.map.values` are the exception: their OUTVAR is a `data.array` the caller has already created.

| function | meaning |
|---|---|
| `data.map.global NAME` | create an empty map as a global variable, so it outlives the function that makes it; status 1 when NAME is already taken, by a map or any other variable (`data.map.undeclare` it first). `data.map.declare` is its old name, kept for now (the same function) |
| `data.map.local NAME...` | inside a function, make each NAME an empty map local to that function: write `data.map.local M` where you would write `local M`. bash 4.3+ and zsh: the alias `data.map.local` is `local -A`, so the shell reads it as `local -A M` in your function, a real local that is gone when it returns. ksh93: `local.ksh` saves the old NAME in the calling function's frame and puts it back when that function returns, as `data.array.local` does (lib/data/array/DESIGN.md, "ksh93"): a real local too. bash 3.2 to 4.2 and sh: no associative arrays here, and an emulated map is several variables one `local` cannot cover, so there the map is global: `data.map.local` creates it with `data.map.global`, or empties it when it is already a map (a function can run it on every call); it outlives the function, and functions that call each other share a map of the same name |
| `data.map.undeclare NAME...` | remove each map NAME. Status 1 when any NAME is read-only, 2 for no NAME or when any NAME is not a map (2 wins over 1); on a non-zero status none is removed. A NAME given twice is removed once |
| `data.map.copy SRC DST` | copy SRC into a new map DST (created with `data.map.global`; a copy of a read-only map is writable); status 1 when DST is taken, 2 when SRC is not a map |
| `data.map.native MAP OUT` | copy the map MAP into OUT, the caller's own native associative array (`local -A OUT`, `typeset -A OUT` ...), so code in a per-shell file can use `"${OUT[$k]}"` and `"${!OUT[@]}"` directly. OUT is a native variable, not a map: no `data.map` or `data.array` function touches it. Its keys are replaced by MAP's; it may be MAP. It must already be an associative array, checked with the shell's own type test (bash 4.4+ `${OUT@a}`, `declare -p` in a subshell in 4.3 or for an empty one in 4.4; zsh `${(tP)2}`; ksh93 `${@OUT}`), because in bash a subscript of anything else is arithmetic and would run a `$(...)` in a key. bash 4.3+ empties it with `()` and copies key by key through namerefs; zsh assigns `("${(@kv)MAP}")` under `noksharrays`; ksh93 empties it with `unset` and `typeset -A` (as `clear` does) and copies key by key. Status 1 where there is no native map: dash and bash 3.2 (no associative arrays) and bash 4.0 to 4.2 (maps emulated), with OUT left alone; 2 for the wrong argument count, a MAP that is not a map, a bad OUT name or an OUT that is not an associative array |
| `data.map.readonly NAME` | make the map read-only until the shell ends: reads work, `set`, `delete`, `clear`, `undeclare` return 1 and change nothing; status 2 when NAME is not a map |
| `data.map.ismap NAME...` | status 0 if every NAME is a map (made by `data.map.global`, `data.map.local` or `data.map.copy`, empty or not; natively, any associative array), 1 if at least one is not (unset, an ordinary variable, an array); 2 for no NAME or a bad name. Every NAME is checked, so a bad name gives 2 even when it follows one that is not a map (the same rule as `data.map.clear`: 2 beats 1). One NAME is the case every other `data.map.*` function uses. bash 5 `${NAME@a}`, zsh `${(tP)1}`, ksh93 `${@NAME}`, the default `NAME__tab`; bash 4.4 `${NAME@a}` when it shows `A`, else `declare -p` in a subshell (only an empty map, or a name that is not one, forks); bash 4.3 always `declare -p` in a subshell |
| `data.map.clear NAME...` | remove every key of each map, keep the maps. Every NAME is checked before any is cleared: no NAME or one that is not a map is status 2, a read-only map (`data.map.readonly`) status 1, and then nothing is cleared |
| `data.map.get NAME KEY [OUTVAR]` | the value; a missing key gives an empty string |
| `data.map.set NAME KEY VALUE [KEY VALUE ...]` | store each pair, in order; an existing key is overwritten (a key given twice keeps its last value); status 2, with nothing stored, when a KEY has no VALUE |
| `data.map.get_fast NAME KEY [OUTVAR]` / `data.map.set_fast NAME KEY VALUE [KEY VALUE ...]` | `get` and `set` without their checks, for hot paths whose NAME (a map, not read-only) and OUTVAR the caller's own code made: nothing is checked (not even that the pairs are whole), and in bash an OUTVAR such as `x[$(cmd)]` would run cmd (`printf -v` evaluates the subscript), so never pass outside text. bash 4.3+ (nameref) and zsh (`${(P)1}`, `eval "name[\$1]=\$2"`) access the map directly. `set_fast` is where a map is written in every shell: `set` makes its checks once and calls it, so the portable default's `set_fast` is the emulation's store loop and pays for no check; the portable `get_fast` is `get` itself (`SHLIBS_ALIAS`), since the emulation finds a map through its key table, which is the check. Measured on macOS, us per call: get 37 → 12 (bash 5.3), 30 → 10 (zsh); set 27 → 9, 21 → 9. In bash 4.3/4.4 the gain is larger: there `ismap` runs `declare -p` in a subshell. Used by lib/json/_store |
| `data.map.has NAME KEY` | status 0 if the key exists, even with an empty value; 1 if not; an empty KEY is never present |
| `data.map.equals NAME KEY STRING` | status 0 if the key exists and its value is exactly STRING (text, not a pattern); 1 if it differs or the key is missing (a missing key does not equal ""); 2 bad name or not three arguments |
| `data.map.istrue NAME KEY` / `data.map.isfalse NAME KEY` | status 0 if the value is exactly `true` / `false` (as `docopt.parse` stores flags and commands); 1 otherwise, a missing key included, so `isfalse` is not "not `istrue`"; 2 bad name or not two arguments. One file for every shell, on `data.map.equals` |
| `data.map.delete NAME KEY` | remove one key; a missing key is harmless |
| `data.map.print NAME [OUTVAR]` | the map as text: a `NAME = {` line, one `    key = value` line per key in the map's own order (the order keys were added in bash3 and sh, the hash order in bash 4.3+ and zsh), then `}`; an empty map is `NAME = {}`; a value with newlines goes on under its first line, indented to where that value starts; printed, or stored in OUTVAR without the final newline |
| `data.map.keys NAME [ARRAY]` | the keys in no defined order, into an existing `data.array` ARRAY (replacing its elements), or printed one per line |
| `data.map.values NAME [ARRAY]` | the values in no defined order, into an existing `data.array` ARRAY (replacing its elements), or printed one per line |
| `data.map.keylines NAME OUTVAR` | the keys one per line, each ended by a newline, the same in every shell, for `while IFS= read -r k` |
| `data.map.iter NAME ITER` | start a cursor in the variable ITER over the map NAME (see "Cursors"); status 2 for a NAME that is not a map, a bad ITER, or ITER equal to NAME. Calling it again on the same ITER starts over |
| `data.map.next ITER KEYVAR VALVAR` | the next key and value of the cursor, in the current shell (no subshell), so `data.map.iter M it; while data.map.next it k v; do ...; done` can set variables and `break`. Status 0 got one; 1 no more (the cursor is dropped, KEYVAR and VALVAR are left alone); 2 bad name or argument count, ITER given again as KEYVAR or VALVAR (the result would replace the cursor), no such cursor, or the map was undeclared since `iter`. Keys that hold white space, newlines or any other text arrive intact |
| `data.map.iterfree ITER` | drop a cursor left behind by `break`; harmless when it is already gone; one file for every shell |
| `data.map.each NAME FUNC [ARG...]` / `data.map.each NAME <<'EOF'` | call `FUNC ARG... KEY VALUE` for each key of the map, in the current shell, or run the shell code of a here-document (the body) for each, with `$1` the key and `$2` the value (see "Each"); FUNC may be a public dotted name or any function or command. A non-zero status from FUNC or the body stops the loop and is returned; in the body `continue` goes on, `break` stops with status 0 and `return N` with N. No `local` in the body (declare its variables in the caller). The walk is `iter`'s: the keys the map had at the start, a deleted one skipped, an added one not visited, the order not defined. Status 0 every key handled (an empty map included) or a `break`; 2 for no argument, a NAME that is not a map, a FUNC that is not a name of letters, digits, `_` and dots or is not a function or command, a body that is missing (standard input a terminal), empty, has a line starting with `local` or does not parse, or a map undeclared during the walk; otherwise FUNC's or the body's own status. One file for every shell |

Status: 0 ok, 1 not found (`has`), not equal (`equals`, `istrue`, `isfalse`), name taken (`declare`, `copy`'s
DST), read-only map (writes), 2 bad name, or a NAME that is not a map: every function but `declare` and
`ismap` checks `data.map.ismap` first, so an ordinary variable or an array (a `local M` included) is refused
rather than read as a map, written over, or turned into one; nothing is changed or printed and OUTVAR is
left alone. Keys and values may be any text (spaces, `$(...)`,
quotes, `]`, `*`, `@`, leading dashes, control characters ...). An empty key cannot be stored.

`keys` and `values` return a real `data.array`: declare ARRAY with `data.array.local` or
`data.array.global` first, then `data.map.keys M A` / `data.map.values M A` replaces its elements with
the keys or values. Every element arrives intact, including white space, glob characters and `$()`;
order is not defined. Without ARRAY they are printed one per line, which cannot represent text holding
a newline. Code that needs key/value pairs should use `data.map.next` or `data.map.each`.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `NAME` (no extension) | everything that has no native version: bash 3.2 to 4.2, dash | emulation with ordinary variables (below) |
| `NAME.bash` | bash 4.3+ | a native associative array reached through a nameref (`local -n __data_map_ref=$1`) |
| `NAME.zsh` | zsh | a native associative array reached with `${(P)1}` |
| `NAME.ksh` | ksh93 | a native associative array reached with `eval` ("ksh93" below) |
| `common` | imported (`data.map.common`) by every default file, so that one map function can be imported alone | the helpers `__data_map_check`, `__data_map_assign`, `__data_map_find` |

`declare.zsh`, `undeclare.zsh` and `clear.zsh` source the `.bash` file (identical code). All variants
define the same function, `__data_map_NAME`, so there is no dispatch step.

## Default emulation

A map NAME is these variables:

| variable | holds |
|---|---|
| `NAME__tab` | the buckets in use, `" B "` each (`" 3  17  40 "`); its presence is what makes NAME a map |
| `NAME__n` | the next id number: items are `item0`, `item1` ... in the order keys were added |
| `NAME__t<B>` | bucket B's key table, `RS key US id` entries (RS, US: the bytes 0x1E and 0x1F), keys escaped |
| `NAME__itemN_k`, `NAME__itemN_v` | the key of item `itemN`, as it was given, and its value |

`__data_map_find NAME KEY IDVAR [BVAR [EKVAR [TABVAR]]]` hashes KEY to one of 61 buckets (h = its
length, then h = h * 17 + g for its first, last and next-to-last character, g being the character's
ASCII code mod 16, read with one `case`; any other byte is 15; bucket h mod 61), and finds the key
in that bucket's table by pattern matching (`case $tab in *"$RS$key$US"*`, then
`${tab#*"$RS$key$US"}`). It returns the item id, and the bucket, escaped key and table that `set`
and `delete` need, through variables its caller names. `keys`, `values`, `print`, `copy`, `clear` and
`readonly` go through the ids 0 to `NAME__n - 1` (skipping deleted ones) and the bucket list, never
through the tables, so they list keys in the order they were added. The hash runs with `local LC_ALL=C`:
`json.parse` stores its keys in the C locale, and a later lookup in a UTF-8 locale must hash the same
bytes (in bash 3.2 `${#s}` and `${s%?}` count characters there, which put a key like `clé` in a different
bucket). The extra `local` costs a few microseconds per find. Keys and values are copied
between variables, never put in `eval` text: the names that are eval'd are made of NAME, bucket
numbers and ids. Working values are `local`s, each function's with a prefix of its own; the only
globals are the constants `__as_GS`, `__as_RS`, `__as_US` and `__as_nl`, set when `common` is loaded.

**Escaping.** Any key may be stored, except the empty key (`set` does nothing with it, `has` says
no). In a key table a key is escaped, so that it cannot hold the separators: GS (0x1D) becomes GS
`G`, RS becomes GS `R`, US becomes GS `U` (`__data_map_esc`, run only for a key that holds one of
them: one `case` test for the others). Before this, a key with RS or US broke the table, and
`clear` then put text from the key into `eval` (found by lib/json's tests).

**Why buckets.** Every expansion that searches a long string is quadratic in bash 3.2: on a table
of 500 keys, `${tab#*"$RS$key$US"}` took 18 ms, `${tab%%"..."*}` 1 ms, removing a literal prefix
`${tab#"$p"}` 21 ms; on 3000 keys 722 ms, 24 ms and 856 ms; the C locale made no difference. Only
a `case` test stayed cheap (0.3 to 0.4 ms). With one table, a get plus a set cost 0.3 ms at 50
keys, 13.5 ms at 500 and 28 ms at 3000 in bash 3.2 and sh. With 61 buckets, a bucket holds a few
keys: 125 us at 50 keys, 129 us at 500, 146 us at 3000 (bash 3.2; sh 110, 127, 154). The hash costs
a few expansions on the key and one `case` per character it reads, which makes a map of a handful
of keys slightly slower than one table was (a set 85 us at one key, against about 60 us).

## Declaring a taken name

`data.map.global` refuses a name that is already in use rather than reusing or emptying it, so a typo or a
second declaration cannot silently wipe someone else's data. The native version asks `typeset -p NAME`,
which sees every kind of variable in bash and zsh, even one declared without a value. The default can
only test `${NAME+x}` and `${NAME__tab+x}` (the emulated map's key table), so it misses a variable
declared without a value and an empty bash 3 data.array. In dash, a bare `local NAME` is invisible to
`${NAME+x}` (bash and zsh show it as empty), so `data.map.global` cannot refuse that name;
`ismap.test.sh` skips that one case under `dash` and tests an assigned empty local in every shell. The
declare perf test declares a new name per call.

## Why `data.map.local` is an alias

A function can only create a variable local to itself (gone when it returns) or global: nothing it runs
can declare a variable in its caller's scope or change the type of one. bash's `declare -gA` inside a
function goes straight to the true global, and `eval` runs in the function's own scope. An alias is
different: the shell replaces it with its text while it reads the code, so `data.map.local M` becomes
`local -A M` inside the calling function, which owns the local. The alias holds only `local -A`, which
is why it works only inside a function, like `local`.

## No per-map aliases

`data.map.declare` used to make an alias for each map (`NAME.get`, `NAME.set` ...). They are gone: an alias
exists only for code parsed after it is made, so they worked only through `eval` in the code that
declared the map, and they cannot be local.

## Copying

`data.map.copy` declares DST first, so it refuses a taken name the way `data.map.global` does. The default
copies the emulation's variables as they are (key table, counter, each `NAME__itemN_v`), so the copy
keeps SRC's item ids and needs no key lookups; bash copies key by key through namerefs; zsh assigns
`"${(@kv)SRC}"` in one go. Measured on macOS, 13 keys: about 67 us in zsh, 97 us in bash 5.3, 190-245
us in `dash` and bash 3.2. `lib/sys` uses it for `sys.arch.info map VAR`.

## Read-only maps

`data.map.readonly` works in two layers. The first is a marker variable, `NAME__ro`, that every write
(`set`, `delete`, `clear`, `undeclare`) checks first and returns 1 for: one expansion, a few
microseconds, and the same result in every shell. The second is the shell's own `readonly` on the map
(`typeset -gr` on the native array; `readonly` on each variable of an emulated map) and on the
marker, which catches direct writes that bypass `data.map.*`. The marker is needed because the shell's own
error is not an API (measured on macOS, `data.map.set` on a readonly map without the marker):

| shell | what a write to a readonly variable did |
|---|---|
| bash 5.3 | "readonly variable", then the rest of the calling function and of the caller's line were skipped |
| bash 3.2 (emulated) | "readonly variable", and `data.map.set` returned 0: a silent failure |
| zsh 5.9 | "read-only variable", status 1, carries on |
| `dash` (bash --posix) | the shell exited: fatal in a non-interactive POSIX shell (dash and ksh too) |

So a direct write like `M[k]=x` to a read-only map still behaves like that; writes through `data.map.*` do
not. `readonly` cannot be undone, so a read-only map lives until the shell ends, and calling
`data.map.readonly` again returns 0. The native version reads `typeset -p` in a command substitution to
check that NAME is an associative array (a fork, about 0.7-0.9 ms, once per map). `lib/sys` uses it
for `SYS_ARCHINFO`.

## Native variants: things that bit us

- bash: `unset "ref[$k]"` expands the key a second time (running `$(...)`, missing keys with quotes or
  `]`); `unset 'ref[$k]'` expands it once. Namerefs need bash 4.3, which is why 4.0 to 4.2 use the default.
- zsh: `typeset -g "name[$k]=v"` evaluates `$` and `$(...)` in the key and fails on `]`; the setter is
  `eval "name[\$2]=\$3"` with a validated name. With that, even `*`, `@` and `(i)x` are ordinary keys.
- zsh: `keys`/`values` assign real arrays (`${(@kP)1}`); both must run under `noksharrays` or they return
  the first value when `ksh_arrays` is set (as under `shell.compat`).
- bash 3: `data.array.get` on a missing key must clear OUTVAR, or callers that reuse a variable see a stale
  value (this broke docopt).

## ksh93

ksh93 (through shlibs.source: lib/shlibs/DESIGN.md, "ksh") has a `NAME.ksh` for every module with a `.bash`
one; `istrue`, `isfalse`, `keylines`, `iterfree`, `each` and `declare` work as they are, and `__init__`
does not load `common`. A map is reached by name with `eval`, the key always expanded inside the subscript
when the eval runs (`eval "v=\${$1[\$2]}"`), never put in its text. As in lib/data/array (DESIGN.md,
"ksh93"): `${@NAME}` is the type test (`typeset -A` for a map, empty or not), working values are globals
with a prefix, and `data.map.local` is a real local through shlibs.source's frame.

- **Keys holding `[`, `]` or `\`** cannot be removed with `unset` in ksh93u+: it reports success and the
  key stays, whatever the quoting. `delete` builds the map again without such a key; any other key is one
  `unset "NAME[$KEY]"`.
- **The empty key** is a key in ksh93 (bash refuses it): `set_fast` skips it, as the default does.
- **Order**: ksh93 lists the keys sorted; `keys`, `values`, `print` and the cursors follow it (no order is
  promised).
- Read-only maps: `NAME__ro` and `typeset -r`, as in bash.

Measured on macOS (ksh93u+, a busy machine), us per call, against the emulation ksh ran before: `get` 87 →
7, `set` 110 → 9, `has` 75 → 6, `data.map.local` and a `set` in a function 226 → 36, a copy of 13 keys 315
→ 36.

## Cursors (`data.map.iter`, `next`, `iterfree`)

`keys` and `values` cannot be walked in pairs safely: keys that hold white space are split by the
`for k in $OUTVAR` contract, the order is not defined and not the same in the three variants, and each
key then needs a `data.map.get`. A cursor gives each key and its value in one call, intact.

```sh
data.map.iter M it
while data.map.next it k v; do printf '%s = %s\n' "$k" "$v"; done
```

**The cursor is one variable**, `ITER="NAME POS COUNT"` (the map's name, the next position, how many
positions there are). Names are valid identifiers, so the text splits safely on spaces; a cursor named
`M` cannot collide with the map's own `M__tab`, `M__n` (and `iter` refuses ITER equal to NAME, which
would overwrite a native map).

| file | position means | what `iter` does |
|---|---|---|
| `iter`, `next` (default) | the next item id, as in `keys`: insertion order | one `eval` for `NAME__n`; nothing else is copied |
| `iter.bash`, `next.bash` (4.3+) | an index into `ITER__keys` | copies `"${!ref[@]}"` into the array `ITER__keys`, once |
| `iter.zsh`, `next.zsh` | the same, 1-based inside | copies `"${(@kP)1}"` (under `noksharrays`) into `ITER__keys` |

**Semantics, the same in every shell:** the walk is over the keys the map had when `iter` ran. A key
deleted before its turn is skipped; a key added afterwards is not visited; a value changed before its
turn is read as it is then. The order is insertion order in the default and the hash order in the
native versions (as for `keys`: not defined). `next` removes the cursor when it returns 1; after a
`break`, `iterfree` removes it (and `ITER__keys`). Two cursors over one map are independent, so loops
nest. `data.map.clear` followed by new keys while a cursor is open reuses the ids in the default, so
do not do that.

**Why the native `next` reads the key list and the map directly.** The first version used
`data.array.get` and `data.map.has`, which check their arguments on every call, and was slower than the
portable default in the same shell. A loop over 1000 entries in bash 5.3 on the owner's Mac, per
entry, `iter` + `next` until it returns 1:

| version | us per entry |
|---|---|
| native, through `data.array.get` and `data.map.has` | 279 |
| native, key list and map read through namerefs (now) | 59 |
| portable default (`bash --posix`) | 134 |
| `data.map.keys` + `data.map.get` per key | 113 |

`iter` for the same reason builds `ITER__keys` with one native assignment instead of
`data.array.isarray`, `global`, `append` and `length`: 249 us for 50 keys became 69 (bash 5.3), 166 became
36 (zsh). `ITER__keys` is a name `iter` owns, so an old list is unset rather than checked, and the list is a
native array (AGENTS.md: native arrays only with a measured reason, recorded here). `next` calls
`data.map.ismap` only for a key that is missing, to tell a deleted key (skip it) from a map that is
gone (status 2).

Figures from `test/run.sh -v data.map.iter data.map.next data.map.iterfree`, us per call
(`iter`: 50 keys; `next`: 1000-key map; last column `iter` + `iterfree`):

| shell | `iter` | `next` | `iter` + `iterfree` |
|---|---|---|---|
| bash 5.3 | 69 | 61 | 131 |
| zsh 5.9 | 36 | 44 | 82 |
| bash 3.2 (default) | 44 | 106 | 90 |
| `dash` ( default) | 21 | 53 | 41 |

`iterfree` costs more in bash and zsh because it checks for `ITER__keys` with `data.array.isarray`
(a `declare -p` subshell before bash 5); it is called once, after a `break`.

## Each (`data.map.each`)

`data.map.each M FUNC [ARG...]` is the `iter` / `next` / `iterfree` loop written once: it calls
`FUNC ARG... KEY VALUE` for every key, with the FUNC resolution and status rules of `data.array.each` (see
"Each" in `lib/data/array/DESIGN.md`); the item is the pair `data.map.next` gives, KEY then VALUE.
(`data.array.each` now passes the value first, and the index after it only with `--index`.) It takes its
FUNC resolver, `__data_array_map_func`, from `data.array.map`, as `io.each` does.

```sh
show() { printf '%s: %s = %s\n' "$1" "$2" "$3"; }
data.map.each M show entry             # show entry k1 v1, show entry k2 v2, ...

data.map.each M <<'EOF'                # the body: $1 the key, $2 the value
    if [ -z "$2" ]; then echo "$1 is empty"; fi
EOF
```

**The body** is `data.array.each`'s ("The body" in `lib/data/array/DESIGN.md`), with the map's item:
`$1` the key and `$2` the value, the order FUNC gets them in. A map item always has both, so there is no
option (the array's `--index` exists because an element's index is optional). The same rules hold: one
argument means a body; it is read and checked once, before the walk, by `data.heredoc --code`
(lib/data/DESIGN.md: standard input a terminal, an empty body, a line starting with `local`, a body
that does not parse: status 2, nothing run; the parse check is the one subshell, the documented exception
to GUIDE.md's rule); the body's status counts as FUNC's, so a test is written with `if`; `continue`,
`break` (status 0) and `return N` (status N); no `local` in the body, its variables declared in the
caller; it sees `data.map.each`'s own `__dme_*` and `__dml_*` variables. It runs inside
`__data_map_each_loop`, so a `return N` leaves the loop function and `data.map.each` still lowers the
depth. Unlike the array's local cursor, the map's cursor is a global (below), which a `return N` would
leave behind: `data.map.each` frees it after a body walk (`iterfree` of a cursor already gone does
nothing). `break` leaves the loop with `next`'s status 0, which the loop now reads as a clean end and
frees the cursor for.

**The cursor is named for the nesting depth.** The array version keeps its cursor in a `local`, which is
enough for a nested walk. A map's cannot be: the native cursors (`iter.bash`, `iter.zsh`) keep the key list
in a variable named after the cursor, `ITER__keys`, which `iter` creates as a global whatever the cursor's
own scope is. Two walks that share the cursor name (a FUNC that calls `data.map.each` again, on the same
map or another) would share that list, and the inner `iter` would overwrite the outer walk's keys. Each call
therefore takes the cursor `__data_map_each_cN`, N the depth, from the counter `__data_map_each_depth`. This is
a name allocator, not data passed between functions, and it is the only global the function has: it is set
while a `data.map.each` runs and unset when the outermost call returns, so nothing is left behind (the
tests check this after a normal end, a stop, a nested walk and an undeclared map). `data.map.each` is a
wrapper that counts and a loop function `__data_map_each_loop` that does the work, so the depth is lowered on
every way out of the loop; the loop calls `iterfree` itself when FUNC stops it or the map goes away. Pinning
the cursor to one name makes the three nested-walk tests fail in all four shells.

Figures from `test/run.sh -v data.map.each`: one call over 10 keys with `true` as FUNC is 1083 us in bash 5.3,
1569 in bash 3.2, 750 in zsh and 783 in dash, 75 to 155 us a key (the cost of `iter` and `next`, above, plus
the call). The body form (`:`): 1831 us in bash 5.3, 2428 in bash 3.2, 1475 in zsh, 1243 in dash and 628 in
ksh93, most of the difference the parse check's subshell, once a call. A native `each.bash` over the key
list is possible but has not been measured to be worth a second file (AGENTS.md).

## Users

`lib/docopt` keeps its results in the map `DOCOPT` and its option tables in maps. `cmd.shlibs`
(lib/cmd) reads `DOCOPT` with `data.map.get`. `lib/net/http` walks header maps, URL-pair maps, cookie
jars and request options with `data.map.iter`/`data.map.next` (and `data.map.each` for `header.copy`);
`data.map.keylines` is kept for callers that need its line form.

## Tests and benchmark

`test/unit/data/map/*.test.sh` (all shells, `iter`/`next` and `each` included (each: ARG order, the body form ($1 key, $2 value, status, continue/break/return, nested bodies, the cursor a return leaves freed, the local, syntax and empty-body refusals), a stop status, nested walks on one map and on two, three levels deep, a delete and an add during the walk, nothing left behind): the same hostile keys, a delete and an add during the walk, nested cursors, a map undeclared mid-walk, `ksh_arrays` in zsh; including a hostile-key round trip that also checks that
no key was executed; `bash3` and `dash` run them against the default files). The `dash` target runs
`/bin/dash` against the defaults; its only skips are the zsh `ksh_arrays` case, the global-instead-of-local
`data.map.local` case, and the invisible bare-local case above. `test/run.sh -b map`
(`test/bench/data.map.bench.sh`) compares `data.map.*` with native arrays.

Figures from `test/run.sh -b map` on the owner's Mac (macOS, 50 keys, microseconds per call;
`data.map.*` called through its alias, native in brackets):

| op | bash 5.3 | zsh 5.9 | bash 3.2 (portable default) |
|---|---|---|---|
| set | 33.3 (0.7) | 26.4 (0.6) | 136 (n/a) |
| get | 33.9 (1.1) | 24.4 (0.6) | 121 (n/a) |
| has | 25.7 (1.8) | 16.1 (0.5) | 93 (n/a) |
| delete + set | 59.3 (2.0) | 43.0 (1.8) | 313 (n/a) |
| keys | 96.2 (16.2) | 52.0 (4.4) | 1791 (n/a) |
| values | 92.9 (15.2) | 55.4 (4.6) | 1791 (n/a) |

`keys` and `values` now fill a `data.array`, so their figures include one `data.array.fill` dispatch and
the array writes. bash 3.2 has no native associative arrays: it runs the portable default and reports
`n/a` for native (the benchmark gates native comparisons with `shell.bashbefore 4 0`). `delete + set`
got slower: a new key now also stores its key variable and updates the bucket list, and both calls hash
the key.
