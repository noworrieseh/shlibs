# lib/shlibs: the core

The loader (`./shlibs`) sets `SHLIBS_SHELL` (`bash`, `zsh`), `SHLIBS_SHELL_INT` (which implementation files to
use: `bash` (every version), `zsh`, and `sh` when bash runs in POSIX mode, detected from `$SHELLOPTS`, as
`/bin/sh` does on macOS; see AGENTS.md), `SHLIBS_SHELL_VERSION`, `SHLIBS_SRC`, `SHLIBS_CALLER` and
`SHLIBS_LIB`, defines `shlibs.import`, and imports this library. Run as a command it is the `shlibs` tool,
`cmd.shlibs` in lib/cmd (`list`, `info`, `add`, `remove`, `help`, `clean`; no arguments prints the usage,
the same as `--help`). Run
through a link with another name, such as `ln -s shlibs curl`, it runs the lib/cmd function of that
name (`cmd.curl`) with the arguments and exits with its status, when `lib/cmd/NAME` exists and NAME is
a valid name not starting with `__`; any other name (and `shlibs`, `shlibs.sh`) gets `cmd.shlibs`.

These functions are bash/zsh-style code (aliases, `local`, `[[ ]]`): the core does not load in dash or
ksh yet. Making it POSIX is a separate job from the libraries.

| function | meaning |
|---|---|
| `shlibs.import LIB[.FUNC]` | find the implementation file (`FUNC.<SHLIBS_SHELL_INT>`, else `FUNC`), source it, and create the alias `lib.func` for `__lib_func`; a directory is imported through its `__init__`. A file may set `SHLIBS_ALIAS` to bind a different function. A module whose alias exists is skipped (see below) |
| `shlibs.install LIB` | copy a library from `SHLIBS_SOURCES` (directories, or http with wget) into `SHLIBS_LIB` |
| `shlibs.register NAME MODULE` / `shlibs.hasmodule NAME` | make a second alias for a module; test whether an alias exists |
| `shlibs.map FN DEST` | create a function `FN` that calls `DEST` |
| `shlibs.hasfunc FILE FN` / `shlibs.getfunc FILE` | whether a file defines a function; list its functions (a clean sub-shell sources the file) |
| `shlibs.log MSG...` | a debug message: calls `log.debug` (lib/log/DESIGN.md), naming the code that called `shlibs.log`; silent unless `SHLIBS_LOG` enables debug for the caller (`SHLIBS_LOG="info net.tls=debug"`) or `SHLIBS_DEBUG` is set and not 0. Until `shlibs/__init__` imports it, the bootstrap's own `__shlibs_log` writes plain `DEBUG` lines on stderr under `SHLIBS_DEBUG` |
| `shlibs.isvarname NAME...` | status 0 when every NAME is a valid variable name (not empty, a letter or `_` first, then letters, digits, `_`), else 1 (also for no NAME). The one name check: every function that takes an OUTVAR, array or map name uses it before the name reaches `eval`. POSIX, about 2.5-4 us a call for one name, and about as much again for each further name (they are checked in `__shlibs_isvarname_rest`, so a single name pays for no loop); `shlibs/__init__` imports it first |
| `shlibs.retvar VAR VALUE [FLAG]` | assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` |
| `shlibs.printf OUTVAR FORMAT [ARG...]` | printf whose result goes into OUTVAR (or is printed, with no newline added, when OUTVAR is empty), the same in every shell and without a subshell; see below. OUTVAR comes first, as in `printf -v`, because the arguments are open-ended. Status 1 for an invalid number or conversion, 2 for a bad OUTVAR or no FORMAT |
| `shlibs.compat CMD...` | run CMD with bash-style semantics (see below) |
| `shlibs.setting KEY DEFAULT [DESC]`, `shlibs.set KEY VALUE`, `shlibs.get KEY [OUTVAR]`, `shlibs.reset KEY`, `shlibs.settings [LIB]` | module defaults a script can change once instead of on every call (see Settings below) |
| `shlibs.bashbefore MAJOR [MINOR]` | status 0 when the shell is bash older than MAJOR.MINOR (1 otherwise, and outside bash): the guard every `.bash` file that needs a newer bash starts with, `if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/lib/func"; return; fi`, run once at source time; imported right after `isvarname`, before any `.bash` module |
| `shlibs.optionuse OPT...` / `shlibs.optiondone` | turn shell options on and put them back; per-shell files (`.bash`, `.zsh`, `.ksh`) and a POSIX default that handles `set -o` options only (no shopt in sh; one subshell per call) |
| `shlibs.pwd`, `shlibs.realpath`, `shlibs.which`, `shlibs.parentshell`, `shlibs.running` | small helpers used by the loader and the command line (`fs.path.pwd/basename/dirname/realpath` are the public path functions) |

## `shlibs.compat`

`compat` (default) is `"$@"`. `compat.zsh` does `emulate -L zsh; setopt ksh_arrays sh_word_split
typeset_silent` and then `"$@"`, so code written for bash (0-based arrays, `for x in $str`, a repeated
`local`) runs unchanged in zsh, with the caller's options restored on return. Functions that such code
calls (`data.map.*`, `data.array.*`, `str.*`) must also work under those options; the zsh implementations use
`setopt localoptions noksharrays` wherever they expand arrays.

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
  (`lib/docopt/cmd` parses with `--var DOCOPT`).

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
`net.http.fetch -K`, which imports `net.tls` on every call, lost its kept connection each time;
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

## Known bugs (marked `xfail_on` in test/unit/shlibs)

- `register`: `__init__` imports it before `hasmodule`, so the `hasmodule` alias does not exist yet.
- `dirname` adds `./` to a relative path (`a/b` gives `./a`).
- `install` copies a dotted name to the wrong level (`outer.inner` lands in `lib/inner`).
- `import` returns 0 for a library that does not exist.
- `map` expands `$@` unquoted, so an argument with spaces is split.

Tests: `test/unit/shlibs`.
