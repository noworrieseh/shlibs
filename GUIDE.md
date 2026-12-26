# Writing shlibs scripts

How to write shell code with shlibs, whether it is a script you run or a module in `lib/`. The goal is one
piece of code that behaves the same in bash 4.3+, bash 3.2, zsh, POSIX sh and ksh93. `AGENTS.md` adds the
repository's own rules (file layout, testing, performance budgets). Each library's `DESIGN.md` describes
that library.

## A script

```sh
#!/usr/bin/env bash
. shlibs                                         # found on PATH once installed (install.sh)
shlibs.import data.map str.trim version          # every import first, before any code that uses them

main() {
    data.map.local opts                          # a map that belongs to main
    data.map.set opts name "  Andrew  "
    local name ver
    data.map.get opts name name
    str.trim "$name" name
    version.extract "$SHLIBS_SHELL_VERSION" ver      # "5.3.15(1)-release" -> 5.3.15
    version.atleast "$ver" 4.3 || echo "old shell" >&2
    printf 'hello %s\n' "$name"
}

main "$@"
```

From a checkout that is not installed, source it by its path instead (`. "$HOME/Projects/shlibs/shlibs"`).

A script can also start with `#!/usr/bin/env shlibs` instead of sourcing it: shlibs runs it in bash with the
library loaded, and its imports and code are the same.

For a one-liner, `shlibs -c 'sys.arch; sys.os'` runs code with every `lib.func` it names already imported.

In ksh93, which has no `local`, the library's own files are rewritten as they are read so that `local` works
as in bash (lib/shlibs/DESIGN.md, "ksh"). Your script is read by ksh itself: there `local` is `typeset`,
which is not local in a `name()` function. Either keep your functions in a file you read with
`shlibs.source FILE` (after the imports), or write them as `function name {` with `typeset`.
A `local` must start its line (or be the first command of a one-line function) to be rewritten.

## 1. Import at the top

Every public name (`data.map.get`, `str.trim`) is an **alias**. The shell replaces an alias while it *reads*
code, not while it runs it. So:

- Put every `shlibs.import` before the code that uses those names, at the top of the file. A function
  defined before its imports was read without the aliases and fails with "command not found" when it
  runs.
- An import works from the next line on, never on its own line: `shlibs.import sys; sys.arch` on one line
  fails in a file, because the shell read the whole line before the import ran. (`shlibs -c` handles
  this for you.)
- A module imports what it uses at the top of its own file, even modules of its own library.

`shlibs.import lib` loads a whole library, and `shlibs.import lib.func` loads one module. Importing the same
module twice costs nothing.

## 2. Call public names

Call `data.map.get`, never `__data_map_get`. A `__lib_func` is an implementation detail: it can be renamed, and an
alias can be redirected (`data.map.declare` now runs `__data_map_global`).

Call a `__` function only where there is no public name to use:

- an internal helper that has no alias (`__version_split`, `__data_map_find`, `__cmd_takevar`)
- a function of the same module (its alias is made only after its file has been read; a `.bash`/`.zsh`
  file that sources the default counts as the same module)
- the loader itself in `lib/shlibs`
- where a function's *name* is needed rather than a call: `SHLIBS_ALIAS=__data_map_global`, `command -v __net_tls_fetch`

Prefer shlibs functions to external commands: `str.lower` rather than `tr`, `regex.match` rather than `grep`.
Starting a process costs about 750 us. Most shlibs functions cost a few.

A module in `lib/` never calls `cmd.*` (lib/cmd/DESIGN.md): those are commands, for scripts and the
`shlibs` links. Use the function underneath: `fs.file.copyout` for `cat FILE`, `io.fd.copyall` to read a
descriptor to its end, `fs.file.read`, `fs.file.size`, `fs.file.mktemp`, `regex.match`. A script may call
`cmd.*` freely.

Prefer existing shlibs functions to re-implementing what they do, in scripts and in modules alike:
`shell.retvar` to store a result rather than your own `printf -v` or `eval`, `is.varname` to check a
name rather than your own `case` pattern, `str.replaceall` rather than a replacement loop. Before writing
a helper, look for one in `lib/` (each library's `DESIGN.md` lists its functions). If the function you
need is missing or does not fit, add it to the library it belongs in, as a public function with its own
tests, rather than a private copy in your module. A few microseconds saved by inlining is not a reason:
the shared function is the one that is tested in every shell, and fixed once. The exception is code that
runs before the module it would call can be loaded (the loader in `lib/shlibs`, and modules it imports
first); say so in a comment there.

## 3. Write portable shell

Portable code (a script meant for every shell, or a module's default file) uses only what all the
supported shells share. That means POSIX sh, plus `local`.

| instead of | write |
|---|---|
| `local -a a`, `a=(x y)`, `${a[i]}`, `a+=(z)` | `array.local a` / `array.global a x y`, `array.get a i v`, `data.array.append a z` |
| `declare -A m`, `${m[k]}` | `data.map.local m` / `data.map.global m`, `data.map.get m k v` |
| `[[ $s == *x* ]]`, `[[ $s =~ re ]]` | `case $s in *x*)`, `regex.match "$s" re` |
| `${s,,}`, `${s^^}` | `str.lower "$s" v`, `str.upper "$s" v` |
| `printf -v v ...`, `v=$(printf ...)` | `shlibs.printf v ...` |
| `${!name}` | `eval "v=\$$name"` (after `is.varname "$name"`) |
| `<(cmd)` | a here-document, or a temporary file from `fs.file.mktemp` |
| `for x in $str` (split on spaces) | `str.words`/`str.split` into an array; zsh does not split unquoted variables |

Things to know:

- Arrays are indexed from 0 in every shell through `array.*`, even in zsh.
- `data.array.append` adds values to the end; `data.array.push` and `data.array.pop` are a stack,
  whose top is index 0. Use `data.array.remove_at A -1` to take the last element.
- `case` patterns, `${x#pat}`, `${x%pat}`, `${#x}` and `$((...))` are portable and fast. Use them.
- A number with a leading zero is octal in bash's `$((...))` but not in zsh's. Strip the zeros first.
- Don't test which shell is running in portable code. If something must differ, it belongs in a
  per-shell file of a module (section 8), not in your script.

## 4. Keep state local

Global state is a bug waiting to happen. Two functions that share a global, or a caller whose variable
has the same name as yours, will meet.

- Keep working values in `local`s. In a function that takes variable names from its caller, give the
  locals a prefix of its own (`__vbu_i`, `__mpe_k`), so that a local can't hide the caller's variable.
- Pass data between functions through arguments, exit statuses and output variables, never through a
  global that one function sets and another reads.
- Maps:
  - **`data.map.local M`** gives a map that belongs to the function. Write it where you would write `local`.
    It is a real local in bash 4.3+ and zsh. bash 3.2 and sh have no associative arrays, so there it is
    a global map, emptied on each call. Use `data.map.undeclare M` before returning when that matters.
  - **`data.map.global M`** gives a map that outlives the function.
  - The map functions refuse a name that isn't a map (status 2), so a plain `local M` is never misused
    as one.
- Arrays: **`array.local A`** gives an array that belongs to the function (then fill it with
  `data.array.append`). It is a real local in bash (3.2 on) and zsh. POSIX sh has no arrays, so there it is a
  global array, emptied on each call. **`array.global A [VALUE...]`** gives one that outlives the
  function. These two are the only functions that create an array.
  - Every other function that takes an array, in any module, refuses a name that isn't one (status 2):
    `data.array.fill`, `data.array.clear`, and output arrays such as `str.split "$s" , parts` or
    `fs.file.glob '*.txt' files`. Declare the output array first, in the function that uses it:
    `data.array.local parts; str.split "$s" , parts`. This keeps results out of the global namespace
    (a function cannot make a local for its caller) and turns a typo into an error.
  - Module state that must outlive a call is created once, when the module loads, with
    `data.array.isarray A || data.array.global A`, then emptied with `data.array.clear` on each use.
- Constants set once when a module loads (`__as_RS`) are fine. Variables that change between calls are
  not.

## 5. Return results the shlibs way

- **The output variable is the last argument, and optional.** `data.map.get M key value` stores the result in
  `value`; `data.map.get M key` prints it. Use the variable form in your own code: `v=$(fn)` starts a
  subshell (about 750 us), while an output variable costs a few microseconds.
- **Check a variable name before assigning to it.** Use `is.varname "$out" || return 2`, or
  `[ -z "$out" ] || is.varname "$out" || return 2` when it is optional. In zsh a bad name given
  to `typeset` aborts the whole script.
- **Store results with `shell.retvar "$out" "$value"`.** It assigns the output variable, or prints the
  value when there is none. Inside internal helpers, `eval "$out=\$value"` reaches a caller's local as
  well.
- **Status codes:**

  | status | meaning |
  |---|---|
  | 0 | success, true, found |
  | 1 | false, not found, nothing to do (an empty array for `pop`, a key that isn't there) |
  | 2 | usage error: wrong arguments, a bad name, input that isn't valid |

  When there is no result (status 1), set the output variable to empty, so a stale value is never left
  behind.
- **Report failures with `log.error` (lib/log),** not `printf ... >&2`: `log.error "bad path: $p"`.
  The logger adds the level and the calling function (`ERROR __json_walk: bad path: .[`), so the
  message is just what went wrong, with no `lib.func:` prefix. `SHLIBS_LOG` then decides where it goes
  or silences it (`SHLIBS_LOG=off`); by default the stderr logger shows warn and above, so errors still
  appear. `log.error` keeps `$?`, so `log.error "..."; return 2` and `|| { log.error ...; return 2; }`
  work. Call it from the function that found the problem, not through a wrapper of your own: the
  logger names its direct caller. A library whose callers need the text itself keeps it too
  (`json.lasterror`). Print nothing on stdout when the call failed.
  `cmd.*` functions are the exception: they stand in for real commands, so their messages go to stderr
  as the command's would. Older code still prints with `>&2`; convert it when you work on it.

## 6. Performance

Shell code is slow at starting things and fast at everything else. The costs, measured with bash 5.3
on an M-series Mac (bash 3.2 and zsh are in the same range; a G5 is several times slower):

| operation | cost per call |
|---|---|
| a builtin, an assignment, `${x#pat}`, `case`, `$((...))` | about 1 us |
| calling a shell function, one `eval` | a few us |
| a shlibs function with an output variable (`str.trim s v`, `data.map.get M k v`) | 20 to 50 us (`data.map.get` 37, `data.array.get` 45); a `_fast` variant 10 to 15 |
| a subshell: `v=$(fn)`, `( ... )`, one side of a pipe | about 900 us |
| an external command (`/usr/bin/true`, `tr`, `sed`, `date`) | about 2 ms |
| `v=$(printf %s "$x" \| tr A a)`: a subshell and two processes | about 3 ms |

So one subshell costs as much as 30 to 50 shlibs calls, and one external command as much as 100. In a
loop over a thousand lines, that's a second or more instead of a few milliseconds.

**Use the output variable.** Every shlibs function that returns a value takes an optional output
variable as its last argument. Write `str.trim "$s" s` rather than `s=$(str.trim "$s")`: the second form
runs the same function in a subshell and costs about 40 times as much. Print only at the end, or when
the output really is for the user. Write your own functions the same way (section 5).

**Know where the hidden subshells are:**

- `$(...)` and backquotes, including `$(printf ...)`: use `shlibs.printf VAR FORMAT ...` instead.
- Every part of a pipeline. In bash and sh, `cmd | while read -r l; do n=$((n+1)); done` also loses
  `n`, because the loop ran in a subshell (zsh runs the last part in the current shell). Read from a
  file, or from a here-document when the text is in a variable:

  ```sh
  while IFS= read -r l; do n=$((n + 1)); done < "$file"
  while IFS= read -r l; do n=$((n + 1)); done <<EOF
  $text
  EOF
  ```
- `( ... )` grouping: use `{ ...; }` unless you need the separate environment.
- `<(cmd)` (and it isn't portable anyway: section 3).

**Don't start a process for string work.** Matching, cutting, case-changing and counting a string
don't need `grep`, `sed`, `awk`, `cut`, `tr`, `wc` or `basename`:

| instead of | write |
|---|---|
| `echo "$s" \| grep -q x` | `case $s in *x*) ... ;; esac`, or `str.contains "$s" x` |
| `$(basename "$p")`, `$(dirname "$p")` | `path.basename "$p" b`, `path.dirname "$p" d` (or `${p##*/}`) |
| `$(echo "$s" \| tr a-z A-Z)` | `str.upper "$s" s` |
| `$(echo "$s" \| cut -d: -f2)` | `str.field "$s" : 2 f`, or `f=${s#*:}; f=${f%%:*}` |
| `$(printf %s "$s" \| wc -m)` | `${#s}` (characters, in the current locale) |
| `$(cat "$f")` | `file.read "$f" text` |

**Keep work out of loops.** Hoist anything that doesn't change: a pattern or value built from the
same inputs every time, a `date` you only need once. Read a file once with `file.read` or `file.lines` rather than
re-reading it per line. Build a result in a variable and print it once, rather than printing piece by
piece.

**Long strings and long lists.** Most costs grow with the size of the data in ways that are easy to
miss, and they made the first versions of `lib/json` and `str.split` quadratic:

- Every expansion of a variable copies its value, even a test: `[ -n "$big" ]` took 0.8 ms on a
  140 KB string in bash 5. In a loop over a long text, work on a short window of it (refill the
  window now and then: `lib/json/_refill.bash`), test a flag rather than the big variable, and build
  long output in short pieces that are added to the result now and then.
- Cutting the front off a string in a loop (`rest=${rest#*,}`) copies the rest each time. In bash
  3.2 every pattern search on a long string is itself quadratic (`${s#*"key"}`: 18 ms on 7 KB,
  0.7 s on 45 KB), so keep searched strings short: `data.map` hashes keys into small tables for this.
  To split a string, use `str.split`: field splitting (`IFS=,` with globbing off) is linear.
- `set -- "$@" x` copies the whole list: growing a list that way is quadratic (4000 items: 2.2 s
  in bash 5). Push onto a `data.array.*` array, or let field splitting make the list in one step.
- bash 3.2 copies the caller's positional parameters at every function call: do not call functions
  in a loop while `"$@"` holds thousands of words (move them into an array first).
- In zsh every function call gets slower with the number of variables in the shell (an empty
  function: 8 us with a few hundred, 34 us with 10000 arrays), so a design that makes one global per
  item slows down every shlibs call; keep many items in one map (`lib/json/_store.zsh`).
- In dash every array element is a variable, and every variable access slows down as more exist (a
  `data.array.get`: 33 us with a few variables in the shell, 100 us with 16,384; one AES block: 1.4 ms and 16 ms).
  Keep large data as a string or a list of words, not an array, wherever it need not be indexed (SHELLS.md,
  "Byte arrays and maps in sh").
- Where your own code made the names, `data.map.get_fast`, `data.map.set_fast`, `data.array.get_fast`
  and `data.array.set_fast` skip the checks (2 to 4 times faster in bash and zsh). Never give them
  names or indexes that come from outside text.

**Measure before you optimise.** `test/run.sh -v LIB` prints the measured cost of every module next to
its budget. In your own code, `time.now` gives microseconds:
`time.now t0; ...; time.now t1; echo $((t1 - t0)) us` (see lib/time). Where a portable default is slow
in one shell, the fix belongs in shlibs, as a faster `.bash` or `.zsh` file of that module, not as
shell-specific code in your script.

## 7. Never run data as code

- Never `eval` text that came from a caller: keys, values, file contents. `eval` only names you have
  checked with `is.varname`, and pass the data itself through variables:
  `eval "$out=\$value"`, not `eval "$out=$value"`.
- Quote every expansion (`"$x"`), except inside `case` words and assignments.
- Watch the shell-specific traps listed in `AGENTS.md` ("Cross-shell gotchas"). For example, zsh
  evaluates `$(...)` inside a `typeset -g "m[$k]=..."` key, and bash expands `unset "a[$k]"` twice.

## 8. Shell options

Don't leave a shell option changed after your function returns.

- In portable code and in bash files, use `shell.option.enable OPT...` (or `shell.option.disable
  OPT...` to turn options off) and then `shell.option.done` on **every** way out of the function.
  In sh they read options with a one-letter form (noglob, errexit, nounset ...) from `$-`, without
  a subshell.
- In a `.zsh` file, `setopt localoptions ...` is simpler: zsh puts every option back itself when the
  function returns. Functions that expand arrays in zsh use `setopt localoptions noksharrays`.

## 9. Writing a module

A module is one public function, `lib.func`, in `lib/<lib>/<func>`.

- **Files:**
  - `func` is the default and must work in every shell (sections 3 and 4).
  - Add `func.bash` or `func.zsh` only when a shell can do the job faster or needs other syntax.
  - Every bash loads `func.bash`, from 3.2 on. If its code needs a newer bash, start it with a guard
    that hands an older one the default:
    `if shell.bashbefore 4 3; then return 1; fi` (`shlibs.import` then loads the default). If only one detail
    differs, branch on `shell.bashbefore` where the function is defined.
  - A variant that would repeat another one starts from it (`shlibs.base bash`) instead of copying it; one
    that changes only some functions of the default starts with `shlibs.base`. Never source a file by its
    path.
  - Every variant defines the same function, `__lib_func`, and behaves the same.
- **Header:** start with a usage comment that says what the function does, its arguments and output
  variable, each status, and how each variant works:

  ```sh
  shlibs.import data.map.ismap

  # data.map.print NAME [OUTVAR]   the map NAME as text, one key per line ...
  # Status 0; 2 when NAME is not a map, or for a bad OUTVAR.
  #
  # Every variant ... this default (bash 3.2 to 4.2, sh) reads the keys from ...
  __data_map_print() {
  ```
- **Arguments:** check the count and every name first, and return 2 before changing anything.
- **Internal helpers:** name them `__lib_something` and document them where they are defined. Helpers
  several modules share go in an internal file such as `_common` or `_helpers`, imported like a module
  (`shlibs.import version._common`).
- **Another public name:** set `SHLIBS_ALIAS=__other` in the file to make the alias point elsewhere
  (`data.map.declare` → `__data_map_global`). An alias can even expand to shell code (`data.map.local` is
  `local -A`), when the code has to run in the caller.
- **Many names for one function:** when names differ only in the arguments filled in (`m.i32.add` is
  `__m_fix_arith add chk i32`), write rows in the library's `__aliases__` table, not one-line files:
  `m.{T}.add  m.fix._arith  __m_fix_arith add chk {T}`. `shlibs.import` makes only the names imported,
  and the library's `__init__` makes them all with `shlibs.aliases LIB` (lib/shlibs/DESIGN.md). One test
  file covers the table (test/unit/m/names.test.sh).
- **Loading:** add the module to its library's `__init__`, and describe it in that library's
  `DESIGN.md`.
- **Tests:** give it a `test/unit/<lib>/<func>.test.sh` that covers every status and the shells'
  differences, plus a `test_perf` with a budget (see `AGENTS.md`). Run it under bash, bash3, zsh and sh.

## Checklist

- [ ] every `shlibs.import` at the top, before the functions that use it
- [ ] public names everywhere; `__` only where there is no alias
- [ ] no shell-only syntax outside `.bash`/`.zsh` files; `array.*` and `data.map.*` for arrays and maps
- [ ] output arrays declared by the caller (`data.array.local`); only `global`/`local` create arrays
- [ ] `local` for working values, prefixed in functions that take variable names; no shared globals
- [ ] output variable last and optional; names checked; status 0/1/2; output variable emptied on 1
- [ ] no `eval` of caller text; expansions quoted
- [ ] shell options restored (`shell.option.enable`/`disable`/`done`, or `localoptions` in `.zsh`)
- [ ] output variables instead of `$(...)`; no subshell, pipeline or external command in a loop without a reason
- [ ] no loop that searches or cuts a long string, or grows `"$@"`, once per step (section 6, "Long strings and long lists")
- [ ] for a module: a header comment, its `__init__` entry, `DESIGN.md`, tests and `test_perf`
