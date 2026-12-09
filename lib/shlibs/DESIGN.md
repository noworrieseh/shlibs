<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/shlibs: the core

The loader (`./shlibs`) sets `SHLIBS_SHELL` (`bash`, `zsh`, `dash`, `ksh`), `SHLIBS_SHELL_INT` (which implementation files to
use: `bash` (every version), `zsh`, `ksh` (ksh93, see "ksh" below), and `sh` for the POSIX target: bash in POSIX mode, detected from
`$SHELLOPTS`, and dash, the `sh` target in test/shells.conf; see AGENTS.md), `SHLIBS_SHELL_VERSION`,
`SHLIBS_SRC`, `SHLIBS_CALLER` and `SHLIBS_LIB`, defines `shlibs.import`, and imports this library. `SHLIBS_SRC` (the script, absolute, links resolved) is exported, so a child process starts shlibs with `. "$SHLIBS_SRC"`; `SHLIBS_LIB` is the one the caller set, else the `lib` of the installed copy, else the `lib` beside the script (`__shlibs_locate` in the script). An installed copy knows its directory: install.sh writes it into the line `__shlibs_home=''`, so it needs no help from the shell, and `SHLIBS_SRC` is that directory's `shlibs` however the copy was reached (`bin/shlibs`, the `current` link). In a checkout, dash cannot tell where a sourced file is, so its caller sets `SHLIBS_SRC`, as the test harness does. With no library found, sourcing fails (status 1, "shlibs: no library at ..."); there is no fixed fallback path. Loading only reads the library: it creates and copies nothing. While a file is sourced the loader sets `SHLIBS_MODULE` (the module's name) and `SHLIBS_MODULE_FILE` (its file named relative to the library, `str/sub.bash`: a name, not a location) and puts the outer values back. Run as a command it is the `shlibs` tool,
`cmd.shlibs` in lib/cmd (`list`, `info`, `add`, `remove`, `help`, `clean`; no arguments prints the usage,
the same as `--help`). Run
through a link with another name, such as `ln -s shlibs curl`, it runs the lib/cmd function of that
name (`cmd.curl`) with the arguments and exits with its status, when `lib/cmd/NAME` exists and NAME is
a valid name not starting with `__`; any other name (and `shlibs`) gets `cmd.shlibs`. Run as
`shlibs FILE ARG...` where FILE's first line runs shlibs (`#!/usr/bin/env shlibs`, `#!/path/to/shlibs`, env
with options), which is how the system starts such a script, it sources FILE with ARG... (shebang mode);
the first line is read with `read`, so this starts no process. `shlibs -V` prints the `VERSION` file beside
the script.

The core also loads in dash: the loader's here-string, `source`, `[[ ]]` and pattern substitutions were
replaced with POSIX forms, and `hasfunc`/`getfunc` have dash branches. Dash cannot tell a sourced file from the script
that sourced it, so a script may set `SHLIBS_SOURCED=1` before `. PATH/shlibs`. The loader otherwise
treats a file called `shlibs`/`curl`/`wget` (or a link of any name to it) as the command and any other
`$0` as sourced. ksh93 loads too ("ksh" below). `test/framework/harness.sh` now runs all the `shlibs`
tests under `sh` except `bundled` and `export`: `shlibs.export` is disabled in every shell because it
is too slow, and `bundled`'s outside-a-bundle half is tested by the other shells.
`shlibs.aliases` works in dash through `lib/shlibs/_aliases` without a `.sh` variant; `shlibs.map`
generates its target call with a quoted `"$@"`, so arguments containing spaces survive in bash,
bash 3.2, zsh and dash. `lib/token` is retired to `lib/deprecated/token`.

Deprecated libraries live under `lib/deprecated` but keep their old public names (`math.*`,
`data.float.*`). When a name has no file at its normal path, `shlibs.import` tries
`lib/deprecated/<path>` before reporting the name unknown; an existing module is never shadowed by a
deprecated one. `shlibs.export` and a bundle's `shlibs.import` do the same, carrying those files under
`deprecated/...`. See `lib/deprecated/DESIGN.md`.

| function | meaning |
|---|---|
| `shlibs.import LIB[.FUNC]` | find the implementation file (`FUNC.<SHLIBS_SHELL_INT>`, else `FUNC`), source it, and create the alias `lib.func` for `__lib_func`; a directory is imported through its `__init__`. A file may set `SHLIBS_ALIAS` to bind a different function. A module whose alias exists is skipped; a missing normal path falls back to `lib/deprecated` (see above) |
| `shlibs.install LIB` | make a library available: fetch it from an `http` entry of `SHLIBS_SOURCES` (wget) into `SHLIBS_LIB`, which is the cache. It does nothing for a directory entry: directories are read in place (see "Where the library is stored"), so a library one of them holds is already available (status 0, nothing copied). A library already under `lib/deprecated` is not fetched again. The core `shlibs` package must already be in `SHLIBS_LIB`: the loader does not fetch or copy it |
| `shlibs.source FILE [ARG...]` | run FILE in the current shell as `.` does, with ARG... as its positional parameters, and return its status (its last command's, or a top-level `return N`); 2 without FILE. Every file the loader reads goes through it (the bootstrap, `shlibs.import`, `shlibs.base`; the test harness reads a test file with it in ksh), and so does a script run by the shebang mode of `./shlibs`. `.` itself in bash, zsh and sh; in ksh93 the file is rewritten as it is read (`source.ksh`, "ksh" below). The bootstrap loads it first, with `.`, and does not list it in `__shlibs_bootstrapped`: it is running whenever a module is read, so an import never replaces it |
| `shlibs.base [VARIANT]` | in a variant file: source the implementation it builds on, the default (`shlibs.base`) or another variant of the same module (`shlibs.base bash`), found as `shlibs.import` finds files, so no path appears in the variant. Status of the sourced file; 1 when there is no such file; 2 for a bad VARIANT or when nothing is loading. A variant that only wants the default for an old shell does not need it: `return 1` (see `shlibs.bashbefore`) |
| `shlibs.exists NAME [KINDVAR]` | does the library hold NAME (a dotted name), in any variant, in the library or `lib/deprecated`: status 0 and KINDVAR `package` or `module`; 1 and empty when not; 2 for a bad name. Loaded by the bootstrap, because `lib/log` asks it |
| `shlibs.text NAME [OUTVAR]` | the text of a module (its default file, else the file for this shell) or package (`__init__`), printed or stored; asks `shlibs.bundled` first. For code that reads a library file as data: `docopt.read -m cmd.curl`. Status 1 when there is none, 2 for a bad name or OUTVAR |
| `shlibs.path NAME OUTVAR` | a real file for NAME, for the one case where a library file is run by another process (`sh "$path"`, lib/ext/tool/gnutls/_client). Status 1 when the library has no file for it (a bundle does not yet) |
| `shlibs.list [OUTVAR]` / `shlibs.remove NAME` / `shlibs.clean` | the libraries the library holds (root first, then each directory source, each name once), one per line; remove a package or a module (all variants) by dotted name from the root only (status 1 when the root does not hold it, also when only a directory source does; 3 when the files could not be deleted); delete the whole installed library, the root, never a source (refused for an empty or root `SHLIBS_LIB`). What `shlibs list`, `remove` and `clean` call |
| `shlibs.register NAME MODULE` / `shlibs.hasmodule NAME` | make a second alias for a module; test whether an alias exists |
| `shlibs.map FN DEST` | create a function `FN` that calls `DEST` with all its arguments, including ones containing spaces (`DEST "$@"`, quoted in every shell) |
| `shlibs.hasfunc FILE FN` / `shlibs.getfunc FILE` | whether a file defines a function; list its functions. In bash/zsh a clean sub-shell sources the file; in dash `hasfunc` does the same with `command -v` and `getfunc` lists the POSIX function definitions in the file |
| `shlibs.log MSG...` | a debug message: calls `log.debug` (lib/log/DESIGN.md), naming the code that called `shlibs.log`; silent unless `SHLIBS_LOG` enables debug for the caller (`SHLIBS_LOG="info net.tls=debug"`) or `SHLIBS_DEBUG` is set and not 0. Until `shlibs/__init__` imports it, the bootstrap's own `__shlibs_log` writes plain `DEBUG` lines on stderr under `SHLIBS_DEBUG` |
| `shlibs.isvarname NAME...` | status 0 when every NAME is a valid variable name (not empty, a letter or `_` first, then letters, digits, `_`), else 1 (also for no NAME). The one name check: every function that takes an OUTVAR, array or map name uses it before the name reaches `eval`. POSIX, about 2.5-4 us a call for one name, and about as much again for each further name (they are checked in `__shlibs_isvarname_rest`, so a single name pays for no loop); `shlibs/__init__` imports it first |
| `shlibs.retvar VAR VALUE [FLAG]` | assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` |
| `shlibs.printf OUTVAR FORMAT [ARG...]` | printf whose result goes into OUTVAR (or is printed, with no newline added, when OUTVAR is empty), the same in every shell and without a subshell; see below. OUTVAR comes first, as in `printf -v`, because the arguments are open-ended. Status 1 for an invalid number or conversion, 2 for a bad OUTVAR or no FORMAT |
| `shlibs.compat CMD...` | run CMD with bash-style semantics (see below) |
| `shlibs.setting KEY DEFAULT [DESC]`, `shlibs.set KEY VALUE`, `shlibs.get KEY [OUTVAR]`, `shlibs.reset KEY`, `shlibs.settings [LIB]` | module defaults a script can change once instead of on every call (see Settings below) |
| `shlibs.bashbefore MAJOR [MINOR]` | status 0 when the shell is bash older than MAJOR.MINOR (1 otherwise, and outside bash): the guard every `.bash` file that needs a newer bash starts with, `if shlibs.bashbefore 4 3; then return 1; fi`, run once at source time; imported right after `isvarname`, before any `.bash` module |
| `shlibs.optionenable OPT...` / `shlibs.optiondisable OPT...` / `shlibs.optiondone` | turn shell options on, or off, and put them back: each call pushes one group of undo commands onto a stack, `optiondone` pops the last group (whichever pushed it). OPT: `set -o` names everywhere, shopt names in bash, setopt names in zsh; status 1 for an unknown OPT (nothing pushed, nothing changed). The work is in `_option` (`__shlibs_option_push ON OPT...`) and its `.bash`, `.zsh`, `.ksh` files. The POSIX default handles `set -o` options only (no shopt in sh), reads one that has a one-letter form (noglob `f`, errexit `e`, nounset `u` ...) from `$-` with a `case`, and starts a `$(set +o)` subshell only for one without (pipefail), once per call; its working values are locals (they used to be left behind as globals: `__ou_state`, `__ou_saved`, `__ou_opt`, `__od_rest`, `__od_last`). `shlibs.optionuse` is `optionenable`'s old name, kept for now (`SHLIBS_ALIAS`) |
| `shlibs.export SOURCE SHELL FILE` | write FILE, a standalone script for SHELL (`bash`, `zsh`, `sh`) holding SOURCE (a module, which FILE runs with its arguments, or a script that loads shlibs) and every library file it needs; `-` prints it. Not imported by `__init__`: `cmd.shlibs` imports it for `shlibs export`. See "Standalone scripts" below |
| `shlibs.bundled FILE [OUTVAR]` | the text of a library file (`$SHLIBS_LIB/...`) when the code runs from such a script and carries FILE; status 1 otherwise (always, outside one). For code that reads a library file as data: `docopt.read` |
| `shlibs.pwd`, `shlibs.realpath`, `shlibs.which`, `shlibs.parentshell`, `shlibs.running` | small helpers used by the loader and the command line (`fs.path.pwd/basename/dirname/realpath` are the public path functions) |

**Where the library is stored.** Only the functions in `lib/shlibs/exists` build a path into the library:
`__shlibs_store_path REL`, `__shlibs_store_local REL`, `__shlibs_store_root` and `__shlibs_store_name PATH` (the inverse of
the first), each setting `__shlibs_store_p`, and `__shlibs_store_dirs_parse`. `import`, `install`, `_aliases`, `exists`, `text`,
`path`, `list`, `remove` and `clean` use them and nothing else. The library has a root, `SHLIBS_LIB`, where `install` puts what
it fetches and where `remove` and `clean` work, and it reads in place the directories listed in `SHLIBS_SOURCES` (one entry
per line; an `http` entry is fetched by `install` into the root, its cache, and is not searched). A package or module is taken
whole from the first root that holds any file of it, in any variant: the root first, then the directories in the order listed.
So a module's variants never come from two roots, a package may be split between roots module by module, a copy in the root
shadows the same module in a source, and `shlibs.base` finds the default in the root of the variant that asked. With no
directory in `SHLIBS_SOURCES` nothing beyond the root is looked up (9 us a lookup in bash; with two directories 38 us when
the root has it, 120-130 us when the second source or nothing does). The directories parsed from `SHLIBS_SOURCES` are cached
until it or `SHLIBS_LIB` changes. `export` and `_bundle` are the exception for now: in a bundle they replace the library with
a fake `SHLIBS_LIB`, and `shlibs export` does not look in the directory sources. The rule that nothing else reads `SHLIBS_LIB`
is a test, `test/unit/shlibs/sourcing.test.sh`; how sources behave is `test/unit/shlibs/sources.test.sh`.

## `shlibs.compat`

`compat` (default) is `"$@"`. `compat.zsh` does `emulate -L zsh; setopt ksh_arrays sh_word_split
typeset_silent` and then `"$@"`, so code written for bash (0-based arrays, `for x in $str`, a repeated
`local`) runs unchanged in zsh, with the caller's options restored on return. Functions that such code
calls (`data.map.*`, `data.array.*`, `str.*`) must also work under those options; the zsh implementations use
`setopt localoptions noksharrays` wherever they expand arrays. Under `sh` (dash) the default is also a plain
call: there are no native arrays to emulate, so the native-array tests in `compat.test.sh` are skipped
there; the portable `data.array.*` calls work as in every other shell.

## `shlibs.printf`

POSIX sh can only get printf's text into a variable through `$(...)`, which forks a subshell (about
0.7 ms on macOS): printf began as an external command, and a command cannot set its shell's variables.
`printf -v` (bash 3.1+, zsh) can, but sh has no such option. So shlibs has its own printf.

**Files.** `printf` (default, used by `sh`) is a printf written in shell code: it walks FORMAT with
`case` and parameter expansion, takes the arguments from its own positional parameters, and assigns the
result with one `eval`. `printf.bash` and `printf.zsh` call `printf -v` (zsh with `octalzeroes`).
In bash older than 4.3, `printf.bash` sources the default and uses `printf -v` too, except for a call with an argument that
starts with `'` or `"`, which goes to the shell-code formatter, because bash 3.2 gives a byte above 127
as a negative number. In `sh` the alias goes straight to the formatter (`SHLIBS_ALIAS`), saving a call.

**The subset every shell gives the same result for** (tested in `test/unit/shlibs/printf.test.sh`):

- Conversions: `%% %s %b %c %d %i %u %o %x %X`; flags `- + space # 0` (`0` only for numbers); a width and
  a precision, either of which may be `*` (a negative `*` width means `-`, a negative precision none).
- `%e %E %f %F %g %G %a %A` work everywhere, but in `sh` they run the real printf in a subshell: shell
  arithmetic has no fractions.
- Escapes in FORMAT: `\\ \a \b \f \n \r \t \v`, `\ooo` (1 to 3 octal digits, taken modulo 256), `\xHH`
  (1 or 2 hex digits). In a `%b` argument the same, plus `\0ooo`, and `\c`, which ends all output.
- Numbers: decimal, `0x` hex, `0` octal, an optional sign, leading blanks, and `'c` / `"c` for the value of
  byte c. `u`, `o`, `x` and `X` show a negative number as the 64-bit unsigned value it stands for.
- Missing arguments count as empty (0 for numbers); left-over arguments run FORMAT again (when a pass
  used at least one), as POSIX says.
- The call runs in the C locale: widths, precisions and `%c` count bytes, and `'c` gives the byte's value
  0 to 255, so `shlibs.printf v '%d' "'é"` is 195 in every shell.

**Unspecified** (the shells' own printf commands disagree, and so do the variants): a NUL byte (bash
cuts the output there, zsh keeps it, the default drops it); arguments that are not numbers where one is
needed (bash: status 1; zsh evaluates them as arithmetic, so `abc` is 0 and `1+2` is 3); numbers
outside -2^63+1 to 2^63-1; `\"`, `\'`, `\e`, `\E`, `\c` in FORMAT and `\ooo` without the 0 in `%b` (bash
extensions); `%c` of an empty argument (zsh gives NUL); the `0` flag with `%s`; length modifiers such as
`%ld` (zsh rejects them); a lone `%` at the end, or an unknown conversion (all give status 1, with
different partial output).

**Cost.** `printf -v`: about 20-35 us. The shell-code formatter in `sh` (bash 3.2 in POSIX mode, where
every statement costs a few microseconds): about 75 us for text without `%` or `\`, 140-160 us for one
plain `%s` or `%d`, 250-300 us for a conversion with flags or a width, about 440 us for
`'%s=%05d|%x'`; a subshell is about 700 us. The first call that needs a byte by value builds a table of
the bytes 1 to 255 (`__shlibs_pf_tab`, and `__shlibs_pf_b1` ... `__shlibs_pf_b255`) with one
`$(printf)`; after that, bytes and `'c` values are looked up without a process. The locale switches to
C only where bytes are counted or matched.

## Settings

A module default that callers may want to change for a whole script (the name of docopt's result
maps, say) is a *setting*, declared by the module and changed by the script:

```sh
shlibs.import docopt
shlibs.set docopt.var ARGS          # every docopt.parse/value/enabled without --var now uses ARGS
shlibs.get docopt.var v             # ARGS
shlibs.reset docopt.var             # back to DOCOPT
shlibs.settings docopt              # docopt.var=DOCOPT  # the maps ... [default: DOCOPT]
```

| function | meaning |
|---|---|
| `shlibs.setting KEY DEFAULT [DESC]` | module side, when its file is sourced: declare KEY (`lib.name`) with its default and a one-line description. A value set before the import is kept; declaring again is a no-op (each file of a library that uses the setting declares it). Status 2 for a bad KEY |
| `shlibs.set KEY VALUE` | change it; 1 for an undeclared KEY (a typo, or the module is not imported yet), 2 for bad arguments |
| `shlibs.get KEY [OUTVAR]` | its value; 1 for an undeclared KEY |
| `shlibs.reset KEY` | back to the declared default |
| `shlibs.settings [LIB]` | `KEY=VALUE  # DESC [default: D]`, one per line, in declaration order; 1 when there are none |

**Storage.** A setting is the ordinary variable `SHLIBS_CFG_<KEY, dots as _>` (`docopt.var` is
`SHLIBS_CFG_docopt_var`); the registry (`__shlibs_cfg_keys`, `__shlibs_cfgdef_*`, `__shlibs_cfgdoc_*`)
only records what was declared. That gives three things for free:

- **No cost on hot paths.** A module reads its setting with a plain expansion,
  `${SHLIBS_CFG_docopt_var:-DOCOPT}`, not a function call (`shlibs.get` is for scripts).
- **Scoping.** `local SHLIBS_CFG_docopt_var=ARGS` in a function changes the default for that function's
  calls only; `shlibs.set` called there changes the local, like any assignment.
- **Presets.** A value assigned (or exported by a parent process) before the module is imported is kept
  by the declaration. Code that must not follow a caller's setting passes the value explicitly
  (`cmd.docopts` parses with `--var` maps of its own).

An explicit option on a call (`--var VAR`) always wins over the setting. Values are copied, never
evaluated, and the registry does not validate them: a local can hold anything, so the module checks the
value where it uses it (docopt: status 2 for a bad map name). `env.*` refuses `SHLIBS_*` names, so
settings change only through these functions or a local.

## Each module is imported once

A module whose alias exists is already loaded, so `shlibs.import` skips it. Modules import what they
need themselves, so the same module is asked for many times (`shlibs.import sys` asks for
`sys.arch.info` eight times, and before this check each of those re-sourced the whole of `lib/data/map`):
skipping took `shlibs.import sys` from 15-39 ms to 2-9 ms (macOS, all four shells), and lets a file set
up state when it is sourced without guarding against a second run (with the check commented out,
`net.http.client.fetch -K`, which imports `net.tls` on every call, lost its kept connection each time;
`test/unit/shlibs/import.test.sh` covers it). A library directory has no alias of
its own, so its `__init__` is sourced each time and imports only the modules that are missing.

The exception is the bootstrap. Before the library exists, the `shlibs` script defines a minimal
`__shlibs_log` (stderr, `SHLIBS_DEBUG` only) and sources `install` and `import` itself, and makes their aliases, listing each in
`__shlibs_bootstrapped`. `shlibs.import` replaces a listed alias's module the first time it is asked
for (`shlibs/__init__` does that) and drops it from the list, so after start-up the list is empty and
every alias is treated alike.

## Import order and aliases

An alias only exists for code parsed after the import, so a function that calls another module's alias
needs that module imported first. `shlibs/__init__` imports `retvar` and `compat` early for this
reason. The `shlibs` tool (`cmd.shlibs`, which imports docopt) is not part of this library, so importing
shlibs does not load docopt.

`shlibs.realpath` runs in a subshell; scripts should use `fs.path.realpath` (lib/fs/path), which needs none and
also follows a symlink in the last component. It now handles a bare file name and reports a missing
directory on stderr with status 1 (it used zsh's `print`).

## Names from a table: `__aliases__`

Some public names are only an alias for one function with arguments filled in (`m.i32.add` is
`__m_fix_arith add chk i32`). A file per name would be hundreds of one-line modules, each needing a
test. Instead a library may hold a table, `lib/LIB/__aliases__`:

```
T = i8 i16 i32 i64 u8 u16 u32 u64       # values of the placeholder {T}
m.fix.add_wrap  m.fix._arith  __m_fix_arith add wrap
m.{T}.add       m.fix._arith  __m_fix_arith add chk {T}
```

Each row is NAME, NEEDS and TARGET. It makes `alias NAME='TARGET'` after `shlibs.import NEEDS` (`-`
for none). A placeholder makes one row per value. The table is called `__aliases__`, like `__init__`: a
file of the library, not a module. Nothing imports it (its rows are read with `read`), and the export
walk skips `__*__` files when it brings in a whole directory. Its name differs from the loader's code
file lib/shlibs/_aliases, which export scans as code.

**Only what is imported is made.** `shlibs.import` falls back to the table only for a name that has
no file (lib/shlibs/import, after the file test). It uses the table of the nearest library above the
name, and tries an exact row first, then the names under it:

- `shlibs.import m.i32.add` makes one alias.
- `shlibs.import m.i32` makes the m.i32.* names.
- A library's `__init__` makes its share with `shlibs.aliases LIB [PREFIX]`: `m/__init__` makes
  every row, and `m/fix/__init__` makes `shlibs.aliases m m.fix`.

A name made this way is an alias, so a later import skips it, as it skips any loaded module. A
name that exists already is kept.

**Cost.** An exact name is matched without expanding its placeholder: the value is read from the
name, using the text around `{T}`. The prefix mode skips rows whose fixed text cannot match. The
file is read with `read` from disk, or from the bundle's text, with no subshell. In bash 5, one m
name takes about 1.6 ms once its module is loaded. All 572 m names take about 69 ms, or 39 ms when
they all exist already (lib/m/DESIGN.md, Names).

Code: lib/shlibs/_aliases (`__shlibs_aliases_rows`, `__shlibs_aliases_scan`,
`__shlibs_aliases_import`, `__shlibs_aliases_find`) and lib/shlibs/aliases. Tests:
test/unit/shlibs/aliases.test.sh (a fixture table in TEST_DIR) and test/unit/m/names.test.sh.

## Standalone scripts: `shlibs export`

```sh
./shlibs export cmd/curl bash curl.bash        # curl.bash ARGS is cmd.curl ARGS, without shlibs
./shlibs export ./myscript zsh myscript.zsh     # a script that loads shlibs, made standalone
./shlibs export data.map sh map.sh              # a library: a file to source
```

`shlibs.export` (lib/shlibs/export) collects the files and writes the bundle; lib/shlibs/_bundle is the
runtime it copies in, which stands in for the `shlibs` script and lib/shlibs/import.

**What goes in.** A walk from the shlibs library and SOURCE (the module, or the modules a script imports):
each module's file for SHELL as the loader would choose it, `FUNC.SHELL` *and* `FUNC` (the loader falls
back to the default when the shell's file fails: a `.bash` file returns 1 in a bash too old for it, so a
bash bundle runs in 3.2 as in 5.x), a library's `__init__`, and from every file the modules its
`shlibs.import` commands name (continued lines included; an import inside a function too, though it
runs only when called) and the library files it names after `"${SHLIBS_LIB}/"` or `"$SHLIBS_LIB/"` (files
it sources, and files it reads, like lib/cmd/curl for its usage). An import that is not a command
(`echo "use shlibs.import x"`) is not followed. An import whose name is computed (`shlibs.import "$x"`)
cannot be: it is reported on stderr, and at run time it says "not in this bundle". The one computed form
that is handled is a library `__init__` that imports its modules in a loop (`data.map`, `time`,
`version`): such a library brings in its whole directory. A variant's `shlibs.base [VARIANT]` line brings
in the file it starts from (`str/sub.zsh`: `shlibs.base bash` is `str/sub.bash`, `shlibs.base` is
`str/sub`), and in a zsh bundle that file's imports come before the variant's, as for a file it sources at
the top level. `lib/shlibs/import`, `install`, `bundled` and `base` are not copied: the runtime defines
them, and bootstraps `shlibs.base` with log, install and import, because lib/log's variant files call it
while shlibs/__init__ imports `shlibs.log`.

**Table names.** An imported name with no file that a library's `__aliases__` declares brings in
that table, as text read through `shlibs.bundled`, and the NEEDS modules of the rows it matches.
`m.i32.add` brings in only m.fix._arith and what that imports. A library brings in its table and
what all its rows need. A library below one with a table, such as m.fix, brings in the rows under
its name. The bundle's `shlibs.import` falls back to the table as the loader does, so it makes the
same names. The one computed import in lib/shlibs/_aliases (`shlibs.import "$2"`, a row's NEEDS) is
not reported, because the walk follows the rows instead.

**How it loads.** Each file is a single-quoted string, `__shlibs_bundle_tN`, found by its path under
lib/ (`__shlibs_bundle_id`, a generated `case`). `shlibs.import` resolves a name as lib/shlibs/import
does (alias already there, bootstrapped aliases replaced once, `__init__`, `FUNC.$SHLIBS_SHELL_INT` then
`FUNC`, the `deprecated/` fallback for a name with no normal path, `SHLIBS_ALIAS`) and evaluates the text
with `eval` inside a function, where sourcing would have
run it inside `__shlibs_import_register`: the same scope. `. "${SHLIBS_LIB}/x"` in a file is rewritten
to `__shlibs_bundle_source "${SHLIBS_LIB}/x"`, and a `return` at the top of a file returns from that
function as from `.`. `SHLIBS_LIB` is `/dev/null/shlibs-bundle/lib`, a path that cannot exist, so code
that looks for a library file on disk finds nothing rather than a tree that happens to be installed;
`SHLIBS_SRC` and `SHLIBS_CALLER` are the bundle.

**zsh.** zsh parses a whole `eval` string before it runs any of it (bash reads it a command at a time, as
`.` does), so an alias made while a file runs is too late for the rest of it. A zsh bundle therefore
imports, before it evaluates a file, what that file's top-level lines (an import that starts in column
0) import, and what the files they source import (`gcmseal.zsh` sources `gcmseal.bash`, which imports
`m.fix.wordfix`, and then defines functions that call it): `__shlibs_bundle_deps`. bash and sh bundles
have none.

**Scripts.** The line that loads shlibs (`. PATH/shlibs`, `source shlibs`) is replaced by the bundle;
the lines before it stay first, so a `# Usage:` block there is still the first one `docopt.read` finds.
The `#!` line becomes the one for SHELL. A bundle refuses to run in another shell than the one it was
made for (status 2). An sh bundle starts with `#!/bin/sh` and runs in either POSIX shell the loader
calls sh: dash (the sh target the tests use; `SHLIBS_SHELL` is `dash` there, as with the loader) or bash
in POSIX mode (`/bin/sh` on macOS).

**Not yet in a bundle.** The runtime does not define `shlibs.base`, `shlibs.exists`, `shlibs.text`, `shlibs.path`, `shlibs.list`, `shlibs.remove` and `shlibs.clean`, and the walk does not follow `shlibs.base`, so a bundle that includes a module with a variant file (any `.zsh` or `.sh`, most `.bash`) stops with `command not found: shlibs.base`. Export was not a priority when `shlibs.base` replaced `. "${SHLIBS_LIB}/..."`; SOURCING.md has the plan. The sentence below about `lib/log` predates `shlibs.exists` and `SHLIBS_MODULE_FILE`.

**Limits.** A file a library reads from disk under a computed name is not there (lib/log/_common tests
`-d "$SHLIBS_LIB/<rule>"` to tell a library from a function in a `SHLIBS_LOG` rule, so in a bundle a
`lib=level` rule only matches a function of that name; and lib/log/_common.bash names top-level code by
its file under `SHLIBS_LIB`, which a bundle's code has none of). Files outside lib/ (test/support,
`cacert.pem.gz`) are not carried. Size: cmd.curl with the TLS code is about 180 files, 780 KB for bash,
and `--help` takes about 0.2 s (`./curl --help` about 0.15 s: two parses of each file, the assignment and the eval); export takes about 1.5 s.

Tests: `test/unit/shlibs/export.test.sh` (each test exports for the shell under test, runs the bundle
with `HOME=/nonexistent`, and compares a script with its bundle; two tests bundle m table names),
`bundled.test.sh`.

## ksh

ksh93 (93u+ 2012, `/bin/ksh` on macOS) is `SHLIBS_SHELL=ksh`, `SHLIBS_SHELL_INT=ksh`; the loader detects it by
`KSH_VERSION` and `${.sh.version}` (mksh, which has no `.sh.version`, falls through to the dash branch), and
finds itself with `${.sh.file}`. Two ksh93 rules break code that bash, zsh and dash read the same way, and
both are handled in one place, `shlibs.source` (`source.ksh`), so the library's default files run unchanged:

1. **No `local`.** `typeset` makes a local only in a `function NAME {` function, and those are statically
   scoped: a callee cannot see or assign its caller's locals, so `eval "$OUTVAR=..."` and `shlibs.retvar`
   miss them. `typeset -n` does not help: a reference resolves one call level up only (a name passed down
   two calls is looked up in the middle function, then globally), so every function that passes a name on
   would need a rewrite. POSIX functions (`NAME() {`) see their callers' variables as bash does, but have no
   locals at all. So shlibs keeps POSIX functions and emulates `local` on them. While a file is read, each
   line that starts with `local` (or the first command of a one-line function) becomes

   ```sh
   __sk_nm[__sk_n]=a __sk_v[__sk_n]=${a-} __sk_s[__sk_n++]=${a+1} ... ; typeset a=$1 b
   ```

   (a save of each name's value and whether it was set, then the declaration; no call, no eval), and a
   function that has one is renamed `NAME__sk`, with `NAME` defined just before it as

   ```sh
   NAME() { __sk_f[__sk_d++]=$__sk_n NAME__sk "$@" && __shlibs_kleave 0 || __shlibs_kleave $?; }
   ```

   which opens a frame (the assignment before the call keeps the caller's `$?` for the body), runs the body
   and puts back, newest first, every variable saved since the frame began. The result is bash's dynamic
   scoping: a callee assigns its caller's local through an OUTVAR, a local hides an outer variable until the
   function returns, recursion keeps each level's value. Two differences, both as in dash, which the
   portable code already allows for: a `local x` without a value keeps the outer value (bash empties it), and
   so `data.map.ismap` cannot tell a bare local from an unset name. A `local` line that reads `$?` gets the
   status from before its saves (`__sk_q`). A `local` line that ends in a backslash is joined with the lines
   that continue it first, so the names there are saved too (`test_a_local_line_continued_on_the_next`).
   A function with a `data.array.local` or `data.map.local` line is wrapped too, even without a `local`
   line: their `.ksh` files save the old array or map in its frame as `typeset -p` text, which
   `__shlibs_kleave` evals back (lib/data/array/DESIGN.md, "ksh93").
   Only lines that start with `local` are rewritten: a `local` in
   the middle of a line (`if x; then local y; fi`) runs as the alias `local=typeset`, which is not local in
   a POSIX function, and `test_ported_libraries_start_every_local_on_its_line` (source.test.sh) keeps the
   ported libraries free of them. Here-documents are left alone (a test writes module files with them).
2. **A dot script is parsed whole** before any of it runs, so the alias an import at the top of a file
   makes does not exist yet for the functions below it (`. file` and `eval` alike). The rewritten file is cut
   into its top-level commands, and each is run with `eval` before the next is parsed: a command ends
   where the next line starts at the left margin with something that can begin a command and the text so
   far parses, which is checked by defining a throwaway function with it as the body (parsed, never run).
   The same rule makes `./shlibs` itself (a dot script) call the bootstrap's functions by their `__` names
   after the bootstrap, and keeps zsh-only syntax in the loader, `_bundle` and test/framework/compat.sh in
   `eval` strings; and a bare `)` in a pattern (`${x%) = *}`) does not parse in ksh93, so it is quoted
   (`${x%') = '*}`; lib/cmd/shasum, `export`).

   The status goes on from one command to the next as `.` would carry it: before each `eval`,
   `__shlibs_kstatus N` (a function that returns N) sets `$?` to the last command's status, so a file
   whose second command is `exit $?` or `[ $? -eq 0 ]` sees the first's; and `shlibs.source` sets it to
   the caller's `$?` before the first command, in every shell (`__shlibs_source_status` in the default;
   `test_the_status_goes_on_between_commands`).

   Checking costs a parse, so the cutter avoids it: a line is only a candidate end when the next one
   starts at the margin, and is not checked when that next line starts with something that cannot begin a
   command (a space, `#`, `}`, `)`, `;`, `|`, `&`, `then`, `do`, `fi`, `else`, `elif`, `done`, `esac`,
   tested on the first character before the first word: one `case` with all of them cost about 15 us a
   line in ksh93). Comment and blank lines join the command after them, so a chunk of only those is never
   checked; and in the first pass (finding `local`s and functions) a line with none of `()`, `local`, `}` or
   `<<` is skipped on one `case`.

The loader's own few `local`s run before `source.ksh` exists: in ksh the loader defines a function `local`
(typeset; the bootstrap's functions only run at the top level) and the alias `local=typeset` for the code
that is read after it. A script's own code is read line by line by ksh, so its imports work as in bash; a
`local` in a script's POSIX function is `typeset` (not local), so a ksh script either keeps its code in a
file it reads with `shlibs.source`, or uses `function NAME {` with `typeset` (a library function it calls
runs in that function's scope, so OUTVARs reach its locals).

Costs (ksh93u+ on an M-series Mac): rewriting a file takes about 0.6 ms (it was 1.7 ms before the cutter
skipped lines; 100 files: 0.06 s, against 0.03 s to read them; the whole library, 1150 files: about
0.7 s). `. ./shlibs` with the core: 0.10 s, against 0.02-0.07 s in the other shells, which read each file
once; `lib/cmd/docopts` (about 100 files): 0.33 s, against 0.17 s in bash. A
call of a function with locals costs about 3 us for the frame plus about 2.5 us per local (saved and put back):
`str.trim`-style calls take about 14 us, against 8 in bash 5 and 3.5 in ksh without the emulation.

Other ksh93 details found on the way:

- A special builtin that fails ends the script: `alias 'a b'` (an invalid name) did, in `shlibs.import`,
  which now asks `command alias`.
- Arithmetic is long double, a plain double on arm64: integers above 2^53 are rounded
  (`$(( 9007199254740993 ))` is ...992), products overflow to floating point instead of wrapping, and the
  builtin printf rounds the same way. `printf.ksh` keeps a decimal argument as text and works out `%u %o %x
  %X` of a negative or 16-digit number in 32-bit halves. The libraries that need exact 64-bit arithmetic (m,
  crypto and the hashes, data.bytes pack/unpack, data.sequence's largest numbers, rand.random's wide
  ranges) are not ported: test/shells.conf skips them for ksh (`skip=`); net runs with the ext TLS engine.
- `$(...)` of builtins runs without a fork (about 12-20 us), unlike bash: `time.now` and `time.format`
  use `$(printf '%(...)T')` (lib/time/DESIGN.md).
- Options: `set +o` is one line (`set --default --noglob --pipefail ...`, the options that are on), and
  `set -o` a table; the one-letter options are the same letters in `$-` as in sh. `_option.ksh` reads the
  no-letter ones from that line (`__shlibs_option_was`); the default's stack and `optiondone` serve ksh as
  they are.
- No call stack for POSIX functions (as in dash): `shlibs.log` and `log.*` cannot name their caller.
- ksh93u+ crashed (segmentation fault) once, in `net.http.client.crawl`'s tests (not ported, skipped);
  not yet reproduced.

## Known bugs (marked `xfail_on` in test/unit/shlibs)

- `register`: `__init__` imports it before `hasmodule`, so the `hasmodule` alias does not exist yet.
- `dirname` adds `./` to a relative path (`a/b` gives `./a`).
- `install` copies a dotted name to the wrong level (`outer.inner` lands in `lib/inner`).
- `import` returns 0 for a library that does not exist.

Tests: `test/unit/shlibs`.
