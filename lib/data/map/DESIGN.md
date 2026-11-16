# lib/data/map: associative arrays (key/value maps)

Code that needs a map uses `data.map.*` so it runs in every shell. Indexed arrays are `lib/data/array`.

## API

`OUTVAR` is the name of a variable to assign; without it the result is printed.

| function | meaning |
|---|---|
| `data.map.global NAME` | create an empty map as a global variable, so it outlives the function that makes it; status 1 when NAME is already taken, by a map or any other variable (`data.map.undeclare` it first). `data.map.declare` is its old name, kept for now (the same function) |
| `data.map.local NAME...` | inside a function, make each NAME an empty map local to that function: write `data.map.local M` where you would write `local M`. bash 4.3+ and zsh: the alias `data.map.local` is `local -A`, so the shell reads it as `local -A M` in your function, a real local that is gone when it returns. bash 3.2 to 4.2 and sh: no associative arrays, and an emulated map is several variables one `local` cannot cover, so there the map is global: `data.map.local` creates it with `data.map.global`, or empties it when it is already a map (a function can run it on every call); it outlives the function, and functions that call each other share a map of the same name |
| `data.map.undeclare NAME` | remove the map |
| `data.map.copy SRC DST` | copy SRC into a new map DST (created with `data.map.global`; a copy of a read-only map is writable); status 1 when DST is taken, 2 when SRC is not a map |
| `data.map.readonly NAME` | make the map read-only until the shell ends: reads work, `set`, `delete`, `clear`, `undeclare` return 1 and change nothing; status 2 when NAME is not a map |
| `data.map.ismap NAME` | status 0 if NAME is a map (made by `data.map.global`, `data.map.local` or `data.map.copy`, empty or not; natively, any associative array), 1 if not (unset, an ordinary variable, an array); 2 bad name. bash 5 `${NAME@a}`, zsh `${(tP)1}`, the default `NAME__tab`; bash 4.4 `${NAME@a}` when it shows `A`, else `declare -p` in a subshell (only an empty map, or a name that is not one, forks); bash 4.3 always `declare -p` in a subshell |
| `data.map.clear NAME` | remove every key, keep the map |
| `data.map.get NAME KEY [OUTVAR]` | the value; a missing key gives an empty string |
| `data.map.set NAME KEY VALUE` | store; an existing key is overwritten |
| `data.map.has NAME KEY` | status 0 if the key exists, even with an empty value; 1 if not; an empty KEY is never present |
| `data.map.equals NAME KEY STRING` | status 0 if the key exists and its value is exactly STRING (text, not a pattern); 1 if it differs or the key is missing (a missing key does not equal ""); 2 bad name or not three arguments |
| `data.map.istrue NAME KEY` / `data.map.isfalse NAME KEY` | status 0 if the value is exactly `true` / `false` (as `docopt.parse` stores flags and commands); 1 otherwise, a missing key included, so `isfalse` is not "not `istrue`"; 2 bad name or not two arguments. One file for every shell, on `data.map.equals` |
| `data.map.delete NAME KEY` | remove one key; a missing key is harmless |
| `data.map.print NAME [OUTVAR]` | the map as text: a `NAME = {` line, one `    key = value` line per key in the map's own order (the order keys were added in bash3 and sh, the hash order in bash 4.3+ and zsh), then `}`; an empty map is `NAME = {}`; a value with newlines goes on under its first line, indented to where that value starts; printed, or stored in OUTVAR without the final newline |
| `data.map.keys NAME [OUTVAR]` / `data.map.values NAME [OUTVAR]` | one per line, in no defined order |

Status: 0 ok, 1 not found (`has`), not equal (`equals`, `istrue`, `isfalse`), name taken (`declare`, `copy`'s
DST), read-only map (writes), 2 bad name, or a NAME that is not a map: every function but `declare` and
`ismap` checks `data.map.ismap` first, so an ordinary variable or an array (a `local M` included) is refused
rather than read as a map, written over, or turned into one; nothing is changed or printed and OUTVAR is
left alone. Keys and values may be any text (spaces, `$(...)`,
quotes, `]`, `*`, `@`, leading dashes, ...). One exception in the default implementation: a key must not
contain the control characters 0x1E or 0x1F. An empty key cannot be stored.

`keys` and `values` do not promise a real array (POSIX has none): the contract is "iterate with an
unquoted `for k in $OUTVAR`", which holds for a newline-separated string (bash, POSIX) and for an array
(zsh). Keys that contain white space are split by such a loop. Code that needs every key intact keeps
its own `data.array.*` list of them (`DOCOPT_NAMES` in lib/docopt/parse).

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `NAME` (no extension) | everything that has no native version: bash 3.2 to 4.2, dash, ksh | emulation with ordinary variables (below) |
| `NAME.bash` | bash 4.3+ | a native associative array reached through a nameref (`local -n __data_map_ref=$1`) |
| `NAME.zsh` | zsh | a native associative array reached with `${(P)1}` |
| `common` | imported (`data.map.common`) by every default file, so that one map function can be imported alone | the helpers `__data_map_check`, `__data_map_assign`, `__data_map_find` |

`declare.zsh`, `undeclare.zsh` and `clear.zsh` source the `.bash` file (identical code). All variants
define the same function, `__data_map_NAME`, so there is no dispatch step.

## Default emulation

A map NAME is three kinds of variable: `NAME__tab`, the key table (`RS key US id` entries, RS and US
being the control characters 0x1E and 0x1F); `NAME__n`, the next id number; and `NAME__itemN_v`, the
value of the item whose id is `itemN`. A key is found by pattern matching on the table
(`case $tab in *"$RS$key$US"*`, then `${tab#*"$RS$key$US"}`), so a lookup is a fixed number of
expansions however many keys there are. Keys and values are copied between variables, never put in
`eval` text. Working values are `local`s, each function's with a prefix of its own, and `__data_map_find NAME
KEY IDVAR [TABVAR]` returns the item id (and the table) through the variables its caller names, so
nothing is left behind; the only globals are the constants `__as_RS`, `__as_US` and `__as_nl`, set when
`common` is loaded.

Speed depends on how fast the shell does pattern matching on a long string. At 50 keys: about 100 us
per operation in bash 3.2, 15 us in ksh93, 400 us in dash. Hashing the key into a variable name would
make it constant in dash too; it has not been needed yet. The native variants take a few us.

## Declaring a taken name

`data.map.global` refuses a name that is already in use rather than reusing or emptying it, so a typo or a
second declaration cannot silently wipe someone else's data. The native version asks `typeset -p NAME`,
which sees every kind of variable in bash and zsh, even one declared without a value. The default can
only test `${NAME+x}` and `${NAME__tab+x}` (the emulated map's key table), so it misses a variable
declared without a value and an empty bash 3 data.array. The declare perf test declares a new name per call.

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
us in `sh` and bash 3.2. `lib/sys` uses it for `sys.arch.info map VAR`.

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
| `sh` (bash --posix) | the shell exited: fatal in a non-interactive POSIX shell (dash and ksh too) |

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
  the first value when `ksh_arrays` is set (as under `shlibs.compat`).
- bash 3: `data.array.get` on a missing key must clear OUTVAR, or callers that reuse a variable see a stale
  value (this broke docopt).

## Users

`lib/docopt` keeps its results in the map `DOCOPT` and its option tables in maps. `cmd.shlibs`
(lib/cmd) reads `DOCOPT` with `data.map.get`.

## Tests and benchmark

`test/unit/map/*.test.sh` (all shells, including a 20-key hostile-key round trip that also checks that
no key was executed; `bash3` and `sh` run them against the default files). `test/run.sh -b map` (`test/bench/data.map.bench.sh`) compares `data.map.*` with native arrays.

Figures from `test/run.sh -b map` on the owner's Mac (macOS, 50 keys, microseconds per call;
`data.map.*` called through its alias, native in brackets):

| op | bash 5.3 | zsh 5.9 | bash 3.2 (portable default) |
|---|---|---|---|
| set | 4.8 (0.4) | 6.7 (0.6) | 105 |
| get | 7.9 (1.2) | 5.4 (0.6) | 113 |
| has | 5.8 (2.1) | 5.3 (0.7) | 99 |
| delete + set | 10.1 (2.3) | 12.1 (1.9) | 73 |
| keys | 11.3 (16.5) | 11.8 (4.4) | 691 |
| values | 11.3 (16.6) | 11.8 (4.4) | 888 |

bash 3.2 has no native associative arrays, so it runs the portable default. Its `keys` and `values` re-slice
the remaining key table for each key, so they grow faster than linearly with the number of keys;
splitting the table once with `IFS=$__as_RS` would make them linear.
