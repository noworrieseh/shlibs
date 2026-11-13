# shlibs: notes for AI agents

A standard library of shell functions that hides the differences between shells,
so scripts can call `str.trim`, `array.get`, `path.abspath` and the like without
caring which shell runs them. Performance matters: prefer constant-time code and
avoid forking a subshell on hot paths.

## Supported shells

| name (TEST_SHELL / SHLIBS_SHELL_INT) | shell |
|---|---|
| `bash` | bash 4.3+ |
| `bash3` | bash 3.2, and also bash 4.0 to 4.2 (the native backend needs namerefs, 4.3+) |
| `zsh` | zsh 5.9 |

ksh and dash are planned but not supported. Do not add syntax that only one
shell accepts outside a per-shell file or an abstraction function.

## Layout

```
shlibs              loader; sets SHLIBS_SHELL, SHLIBS_SHELL_INT, SHLIBS_LIB
bash.init zsh.init  per-shell setup
lib/<library>/      one directory per library (array, docopts, env, file, path, shlibs, str, sys, time)
test/               test framework and unit tests (see Testing)
perf/               benchmark for lib/array vs native associative arrays
test-*.sh           older hand-run scripts (test-main.sh is shared by test-<shell>.sh)
old/ bak*.tar ttt/ zzz/   scratch and backups: ignore
```

There is no git repository. Before a risky edit, copy the file somewhere safe.
Files change under you (the owner edits them too): re-read a file before editing
it, and never overwrite work in progress.

## How loading works

```sh
. ./shlibs
shlibs.import array path str.trim     # a whole library, or one module
```

- `shlibs.import lib.func` finds the implementation, sources it, and creates the
  alias `lib.func` that points at the function `__lib_func`.
- File choice for `lib/<lib>/<func>`: `func.<SHLIBS_SHELL_INT>` (for example
  `head.bash`, `head.zsh`) if it exists, otherwise `func.sh`, otherwise plain `func`
  (the generic POSIX version, which is what bash3 uses when there is no `.bash3`).
- A library directory has an `__init__` that imports its modules. A module file may
  set `SHLIBS_ALIAS` to name a different function (lib/array binds `array.get`
  straight to `__array_<shell>_get`, so there is no dispatch step).
- **Imports go at the top of a script.** Public names are aliases, and an alias only
  exists for code parsed after the import. A library that calls another module's
  alias inside a function must import that module first (this was the cause of the
  path.basename and shlibs.register bugs).
- `SHLIBS_LIB` is hard-coded in `shlibs` to `$HOME/Projects/shlibs/lib`, so tests and
  scripts always use that tree, not the directory they were started from.

## Writing library functions

- **Return values:** the last argument is an optional output variable, as with
  `read`/`printf -v`: `array.get NAME KEY outvar`, `path.abspath P outvar`. Without it,
  print the value. Use the output variable on hot paths: `$(fn)` forks a subshell
  (about 750 us) while an output variable costs a few microseconds.
- Validate output-variable names before assigning (letters, digits, underscore, not
  starting with a digit) and return 2 on a bad one. In zsh an invalid `typeset` name
  aborts the whole script.
- Do not leak globals. Prefix locals in functions that take caller-supplied variable
  names (`__array_ref`, not `_arr`), so a caller's variable cannot collide with them.
- Library code outside the per-shell files (`*.bash`, `*.zsh`, `bash/`, `zsh/`) must not test
  for a shell or use shell-only syntax. Put the difference in shlibs: a per-shell file
  variant, or `shlibs.compat` for code written in bash style. Functions that `shlibs.compat`
  code calls (`array.*`, `str.*`) must work under its zsh options too: use
  `setopt localoptions noksharrays` in zsh implementations that expand arrays.
- Never `eval` caller-supplied text (keys, values). Pass data through variables.
- Missing key: assign an empty string to the output variable, as the bash and zsh
  backends do. Return status: 0 found, 1 not found, 2 usage error.
- `array.has NAME KEY` returns 0 if the key exists, 1 otherwise.

### Cross-shell gotchas found in this codebase

- zsh `typeset -g "name[$key]=value"` evaluates `$` and `$(...)` inside the key.
  `a["$k"]=v` stores the quotes as part of the key; use `a[$k]=v` (unquoted variable).
- zsh does not word-split unquoted scalars. `for x in $str` works in bash, not zsh.
- zsh: `[[ $x ]]` is a syntax error (use `-n`); `${s:i:1}` with a variable named
  like a modifier (`i`, `s`, `e`...) fails (use `${s:$i:1}`); `07777` is decimal
  (use `8#7777`); locals named like special parameters (`aliases`, `status`, `path`)
  break; arrays are 1-based unless `ksh_arrays` is set.
- bash: `${x,,}` and `${x^^}` need 4.0, `printf '%(fmt)T'` 4.2, `declare -g` 4.2,
  namerefs (`local -n`) 4.3. `shopt -q` returns 1 for both an off option and an
  unknown one; `shopt -s` fails only for an unknown one.
- bash 3.2 has no associative arrays: lib/array/bash3 emulates them with variables.
- zsh `set -A name --foo bar` drops a first word that starts with `-` when `ksh_arrays` is on;
  assign with `name=(...)` instead.
- Unquoted `$@` in a generated function (see lib/shlibs/map) splits arguments.

## Testing

```sh
test/run.sh                 # every test, every shell in test/shells.conf
test/run.sh array           # one library
test/run.sh array.get       # one function
test/run.sh -s "zsh bash"   # choose shells (options go before the selector)
test/run.sh -v              # list each test;  -x  list expected failures and skips
```

Run it after any change, in all three shells. It exits non-zero only on a real
failure. A test file lives at `test/unit/<library>/<function>.test.sh`:

```sh
# import: array
setup() { array.declare T; }                       # optional; teardown() too
test_roundtrip() {
    array.set T color blue
    array.get T color r
    assert_eq blue "$r"
}
```

- Assertions: `assert_eq`, `assert_ne`, `assert_empty`, `assert_nonempty`,
  `assert_contains`, `assert_match`, `assert_ok`, `assert_fails`, `assert_rc N 'cmd'`,
  `assert_out EXPECTED 'cmd'`, `assert_file`, `fail`. `run 'cmd'` captures `OUT`,
  `OUTL` (trailing newlines removed), `ERR` and `RC` in the current shell.
- Pass shlibs functions to `run`/`assert_*` as a string, not as `"$@"`: aliases expand
  only when the text is parsed.
- `# import:` header lines make the harness import before the file is read.
- `xfail_on "shells" "reason"` marks a known bug (reported, not a failure; reported
  as XPASS when it starts passing, so remove the marker). `skip_on "shells" "reason" && return 0`
  skips. `test/run.sh -x` lists every known bug with its reason.
- Only syntax common to bash 3, bash 4+ and zsh is allowed in `test/framework`.
  Shell differences belong in `test/framework/compat.sh`.
- Fixtures: each test runs in its own scratch directory (`$TEST_DIR`, also the cwd);
  `$TEST_ROOT` is the repository.

## Performance

`perf/perf.sh [-n OPS] [-r REPEATS] [-s "zsh bash bash3"]` compares lib/array with
native associative arrays. Native access is 100 times or more faster than lib/array
on bash 4+ and zsh, so hot code (docopt) keeps native arrays and uses lib/array only
where bash 3 support is needed. Do not add per-call `eval` dispatch or subshells.

## docopts

`lib/docopts/p` is the shlibs version of the parser and is **not shell aware**: it has no
shell tests and no shell-only syntax. Everything shell-specific comes from shlibs:

- `shlibs.compat CMD...` runs CMD with bash-style semantics (0-based arrays, word splitting,
  silent repeated `local`). It is a plain call in bash and sets zsh options in `compat.zsh`.
  p runs its entry points through it.
- `array.*` holds the results (`DOCOPT` and the internal tables), so it works on bash 3.2,
  bash 4.3+ and zsh. Read a result with `array.get DOCOPT KEY outvar`; where `DOCOPT` is a
  native array (bash 4.3+, zsh) `${DOCOPT[KEY]}` also works.
- `str.regex STRING REGEX [OUTVAR]` and `str.words STRING ARRAYVAR` replace `BASH_REMATCH`
  and `read -a`.

`lib/docopts/p` only parses and is a library: run directly it prints a message and exits 2.
`lib/docopts/cmd` is the docopts-compatible command (`cmd -h USAGE : ARGS`, `-A`, `-G`, `-V`,
`--debug`); it loads `shlibs` from the repository root, sources `p`, and holds the command-line
options, help/version text and the code it emits. The parser exposes a few variables for it
(`DOCOPT_CLI_MODE`, `DOCOPT_NO_HELP`, `DOCOPT_VERSION`, `DOCOPT_OPTIONS_FIRST`; see p's header).
A guard (`_DOCOPT_LOADED`) stops a copy of p that shlibs imports as `lib/docopts/parse` from
running twice. cmd sources p directly, so it works whatever `parse` is.

`lib/docopts/parse` is the older bash-only file that `shlibs.import docopts` still loads.
Replacing it with `p` is a plain copy; afterwards remove the `xfail_on` markers in
`test/unit/docopts/parse.test.sh`. Callers that read `${DOCOPT[...]}` natively
(lib/shlibs/cmdline) do not work on bash 3.

## Working in this repository

- Write generated files with the file-writing tool, or a here-document with a delimiter
  that cannot appear inside the file (a nested `EOF` ends the outer one early).
- Keep scratch work in `/tmp`; do not leave test files or backups in the tree.
- When a test finds a library bug, fix the library or mark the test `xfail_on` with a
  reason that names the cause. Do not weaken the assertion.
