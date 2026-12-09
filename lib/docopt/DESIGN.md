<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/docopt: docopt argument parsing

A pure-shell implementation of docopt: it parses `ARGV` against a docopt help text and stores the result
in the map `DOCOPT`. It never runs a process (not the external `docopts` program, not `sed`).

**It matches docopt-ng**, the maintained Python docopt (github.com/jazzband/docopt-ng, 0.9.0), without its
opt-in `more_magic` spelling correction. Its language-agnostic test suite, `testcases.docopt` (178 cases), and
43 more cases for what that suite leaves out (`extracases.docopt`, expected results produced by docopt-ng)
run as unit tests in every shell (`test/unit/docopt/testcases.test.sh`), comparing values and types; every
case gives exactly docopt-ng's result. Where this file and docopt-ng disagree, docopt-ng is right.

docopt-ng is docopt (github.com/docopt/docopt master, whose suite it extends) with the help-text rules of the
0.6.2 release restored and a few ARGV changes:

| | docopt master | docopt-ng (this) |
|---|---|---|
| option descriptions | only in `options:` sections, which end at a blank or unindented line | any line, before or after the usage section, whose first non-blank is `-` and a non-blank (optionally after `...options:`) |
| spellings in a description | up to the first double space | up to the first double space or the end of the first line |
| usage section | every line with `usage:` is one; there must be exactly one | the first line with the word `usage:`; `usage:` after it, or `options:` inside it, or an empty one, is an error |
| `-1`, `-2.5`, `-1e3`, `-inf` in ARGV | options | arguments (whatever Python's `float()` accepts) |
| ambiguous `--pre` prefix | error at once | an unknown option (so a later `--help` still works) |

## Files

| file | what it is |
|---|---|
| `parse` | the parser, a library (`shlibs.import docopt`; `docopt.parse [--var VAR] DOC [ARG...]`, the only entry point; options-first is `local DOCOPT_OPTIONS_FIRST=1`). One POSIX file for every shell (see "Shell neutrality"). Run directly it prints a message and exits 2 |
| `cmd` | the docopts-compatible command (`cmd -h USAGE : ARGS`, `-A NAME`, `-G PREFIX`, `-V`, `--debug`, `-O`, `-H`, `-s SEP`, `--no-declare`, `--no-mangle`); it loads shlibs itself, so it can be run as `lib/cmd/docopts`. The file keeps the `# Usage:` block and hands the work to `cmd.bash` (bash/zsh) or `cmd.sh` (sh). The code it prints uses `data.array.*` / `data.map.*`, so `eval "$output"` works in every shell |
| `read` | `docopt.read [-m] FILE [OUTVAR]`: prints (or stores in OUTVAR, as `$(...)` would) the first comment block that starts with `# Usage:` and ends at the first empty line, with one level of `#` removed; one file for every shell, a `read` loop with no process (it was awk); status 1 for an unreadable FILE. With `-m`, FILE is the name of a library module or package (`-m cmd.curl`) and the text comes from `shlibs.text`, so the caller need not know where the library is stored. A library FILE that a standalone script made by `shlibs export` carries (`-m cmd.curl`, which is not on disk there) is read from the bundle: `shlibs.text` asks `shlibs.bundled` first |
| `usage` | `docopt.usage DOC [OUTVAR]`: the help text of DOC as `-h`/`--help` shows it, DOC without its leading and trailing empty lines, printed with one newline (or stored in OUTVAR without it); status 2 for wrong arguments. `docopt.parse` prints its help with it (and fills `DOCOPT_HELP_OUTPUT` with it in `DOCOPT_CLI_MODE`), and a caller that handles `-h` itself (`DOCOPT_NO_HELP=1`, as `cmd.curl` does) calls it for its help and its usage errors (`docopt.usage "$doc" >&2`); one file for every shell, no process |
| `enabled` | `docopt.enabled [--var VAR] KEY`: status 0 if the last parse set KEY to `true` in DOCOPT (a command or flag that was given), 1 otherwise (false, a value, a count, or no such KEY), 2 for not one argument; `data.map.istrue DOCOPT KEY`, one file for every shell |
| `value` | `docopt.value [--var VAR] KEY [OUTVAR]`: the value the last parse gave KEY in DOCOPT (true/false, a count, text, empty for None); a list KEY gives its elements one per line; status 1 when KEY is not a key of the parse, 2 for wrong arguments; one file for every shell |
| `values` | `docopt.values [--var VAR] KEY ARRAYVAR`: fill ARRAYVAR (an existing `data.array`) with the values of KEY (a list's elements, in order, or one scalar); status 1 when KEY is not a key of the parse (ARRAYVAR set empty), 2 for wrong arguments; one file for every shell |
| `iter` | `docopt.iter [--var VAR] ITER`: start a cursor ITER over the keys of the last parse (a `data.array.iter` cursor over `VAR_NAMES`); status 2 for a bad ITER (also one named VAR, `VAR_TYPE` or `VAR_NAMES`, which would replace the results), wrong arguments or a VAR that is not a map; one file for every shell |
| `next` | `docopt.next ITER KEYVAR TYPEVAR ARRAYVAR`: the next key the parse set, its type and its values (in an existing `data.array`); see "Walking the keys that are set"; status 1 at the end, 2 for wrong arguments; one file for every shell |
| `__init__` | imports `read`, `parse`, `enabled`, `value`, `values`, `iter`, `next` and `usage` |
| `validation/` | `docopt.validation.add` and `check`: formats for a parse's values, registered by the command (its own package, `shlibs.import docopt.validation`; lib/docopt/validation/DESIGN.md) |

## Results

What Python's `docopt()` returns, in three variables (all cleared by every parse):

| variable | what |
|---|---|
| `DOCOPT` (map) | the values: `true`/`false`, a count, a string, or an empty string for None; a list is `KEY,#` (its length) and `KEY,0`, `KEY,1`, ... |
| `DOCOPT_TYPE` (map) | the Python type of each KEY: `bool`, `int`, `str`, `none` or `list` (only KEY, not `KEY,#`) |
| `DOCOPT_NAMES` (`data.array.*` array) | the KEYs, in Usage order. Iterate this, not `data.map.keys`, whose order is not defined (`<input file>`) |

With `--var VAR` (or `--var=VAR`) first, the three are `VAR`, `VAR_TYPE` and `VAR_NAMES` instead and
`DOCOPT*` is left alone (`docopt.value` and `docopt.enabled` take the same `--var VAR`); `VAR` and
`VAR_TYPE` are made global maps unless they are maps already (status 2 for a bad name or a variable
that is not a map). The default name, `DOCOPT`, is the setting `docopt.var` (lib/shlibs/DESIGN.md,
"Settings"): after `shlibs.set docopt.var ARGS`, calls without `--var` use `ARGS`, `ARGS_TYPE` and
`ARGS_NAMES`; `local SHLIBS_CFG_docopt_var=ARGS` does it for one function. `lib/cmd/docopts` always
parses with `--var DOCOPT`. Read a value with `data.map.get DOCOPT KEY OUTVAR`. The keys are exactly Python's: the options, arguments and
commands of Usage, plus the described options that `[options]` stands for. An option that is only
described, with no `[options]` in Usage, is not in the result (and is an error if given).
Types follow Python: a flag or a command is a bool, or an int count when it can repeat; an option that takes a
value is its value, its `[default: ...]`, or None; `<arg>` and `ARG` are a str or None; anything that can
repeat and takes a value is a list (a repeated option's default is split into words).

Exit status 64, with `docopt: MESSAGE` on stderr: the arguments do not match (Python's `DocoptExit`), or the
help text is malformed (Python's `DocoptLanguageError`: no, empty or several `usage:` sections, `options:`
in the usage section, an unmatched bracket, an option described twice, ...). Variables the caller may set (usually as locals): `DOCOPT_OPTIONS_FIRST=1`, `DOCOPT_NO_HELP=1`
(Python's `help=False`; also turns off `--version`), `DOCOPT_VERSION=TEXT` (Python's `version`),
`DOCOPT_CLI_MODE=1` (return instead of printing and exiting: `DOCOPT_HELP_REQUESTED`, `DOCOPT_HELP_OUTPUT`,
`DOCOPT_VERSION_REQUESTED`). Help prints the whole help text, as Python does.

### Repeated options: the setting `docopt.repeat`

An option the usage does not let repeat (no `...`, not written twice) and that ARGV gives twice is,
in docopt-ng, an error: the second one is left over, so the arguments do not match (status 64;
`testcases.docopt` checks it). Most commands do otherwise: curl, and a wrapper that puts defaults
before `"$@"` (`curl -X GET "$@"`), expect the last one to win. `shlibs.set docopt.repeat last` (or
`local SHLIBS_CFG_docopt_repeat=last`) does that:

- `-X GET -X POST` gives `POST`; `-X GET --request PUT` gives `PUT` (one option, two spellings);
  `-k -k` gives `true`.
- Options the usage lets repeat are unchanged: `[-H <h>]...` collects every value, `-v...` counts,
  and `[-v | -vv | -vvv]` given `-vvvv` is still an error. Unknown options and positionals too.

`_docopt_last` does it in one pass before matching: after `_docopt_fix` has marked which leaves repeat,
it drops from the matcher's list every occurrence but the last of each single option. Anything else
than `error` or `last` is status 2. `lib/cmd/docopts` always parses with `error`, as docopts does. In
`last` mode the docopt-ng suite differs in exactly one case, `usage: prog [options] [-a]` with `-aa`.

## Walking the keys that are set: `docopt.iter` and `docopt.next`

A command that turns each option it was given into something (a request option, a setting) walks the
result instead of asking for every key in the usage:

```sh
data.array.local vals                       # the caller declares it; docopt.next only fills it
docopt.iter --var args it
while docopt.next it key type vals; do
    case $key in
        --header) data.array.each vals add_header ;;
        --name)   data.array.get vals 0 name ;;
    esac
done
```

Keys come in `VAR_NAMES` order (Usage order, not ARGV order), options, arguments and commands alike (an
option's key starts with `-`). `docopt.next` skips what the parse did not set and gives the rest in one
shape, whatever the docopt type:

| type | set when | `ARRAYVAR` |
|---|---|---|
| `bool` | `true` | empty |
| `int` | a count above 0 | one element, the count |
| `str` | it has a value | one element (it may be empty) |
| `list` | one element or more | the elements, in order |

False, 0, `none` and an empty list are not returned.

- **"Set" includes defaults.** docopt does not say whether ARGV or `[default: x]` gave a `str` its value,
  so an option with a default is always returned. A caller that must tell the two apart cannot, from the
  result maps alone.
- **Values are an array, not a string.** `docopt.value` joins a list's elements with newlines, which loses
  a value that holds one (`-d $'a\nb'`); the array keeps every value intact.
- **The cursor is `data.array.iter`'s.** `docopt.iter` is a cursor over `VAR_NAMES`, so `break` leaves it
  behind and `data.array.iterfree` drops it; `docopt.next` finds the maps from the array's name. A cursor
  named VAR, `VAR_TYPE` or `VAR_NAMES` is refused: it would replace the results.
- **No arrays made for the caller**, as everywhere in shlibs: `ARRAYVAR` must be a
  `data.array` that exists (status 2 otherwise), as `docopt.values` requires.
- **Not covered:** ARGV order across keys (which would fix `cmd.curl`'s `-d`/`--data-raw` ordering) needs
  the parser to record where each option was given; the result maps do not have it.

`docopt.validation.checkall` is a walk over the same `VAR_NAMES`; it is not built on `docopt.next` yet.

## How `parse` works

It is a port of `docopt.py`, function for function; the comments name the Python function each part
follows. `docopt.parse` (`__docopt_parse`, the only entry point) is one function; in zsh it turns `sh_word_split` on
(`shlibs.optionenable`) after checking its arguments, which the parser needs because it splits unquoted
strings into words, and puts it back (`shlibs.optiondone`) at its single exit (the rest of the function runs
once inside a `while :` loop, so each exit is a `break`):

1. **Sections** (`_docopt_doc_sections`: `parse_docstring_sections`, `lint_docstring`): the usage section
   is the first line with the word `usage:` (any case), from after its last `usage:`, and the indented lines
   after it; the text before and after it is where options are described.
2. **Options** (`_docopt_parse_options`, `_docopt_option_start`, `_docopt_option_text`: `parse_options`,
   `Option.parse`): a description starts at a line whose first non-blank is `-` and a non-blank (or after
   `options:` on the line) and runs to the next one, so wrapped descriptions and their `[default: x]` work.
   An option spelled the same in two descriptions is an error where it is used.
3. **Usage** (`_docopt_formal`, `_docopt_tokenize_pattern`, `_dp_expr`/`_dp_seq`/`_dp_atom`/`_dp_long`/
   `_dp_shorts`): every appearance of the program name starts an alternative, then a recursive-descent parse
   builds the pattern tree. An option in Usage that no `options:` section describes is added to the option
   table: a flag unless written `--opt=<v>`, so in `-t <y>` the `<y>` is an argument.
4. **ARGV** (`_docopt_parse_argv`): `--` and everything after it are arguments (a `[--]` in Usage is a
   command that matches it), a word that is a number (`_da_isnumber`: `validate.float`, plus the white space
   and underscore rules of Python's `float()`) is an argument, long options may be
   abbreviated to a unique prefix, unknown options are kept (they then fail to match).
5. `[options]` gets the described options not elsewhere in Usage (each description, so one described twice
   is there twice); `-h`/`--help` and `--version` are acted
   on (Python's `extras`).
6. **Repeats** (`_docopt_mult`, `_docopt_fix`: `fix_repeating_arguments`): a leaf that can appear twice in
   one way through the pattern counts (a flag or command) or collects a list. Python expands the pattern
   into every way through it; the most times one leaf can appear is the sum over a sequence, the maximum over
   an Either and double under `...`, so one walk of the tree gives the same answer without the expansion.
7. **Matching** (`_dm`: `Pattern.match`): greedy, no backtracking, exactly as Python. Required needs each
   child in order; Optional takes what it can; OneOrMore repeats while it matches and consumes; Either tries
   every branch and keeps the one that leaves the fewest arguments (the first such). So `<src>... <dst>` can
   never match (Python's too), and in `go [(left|right) [fast]] [<rest>...]` `left fast` are commands.
8. **Results** (`_docopt_results`): every leaf's default, overridden by what matched.

### The cache

Steps 1, 2, 3, 5 (`[options]`) and 6 depend only on DOC, so `_docopt_build` does them, with what
`_docopt_last` (the single options' ids, `_DC_SINGLE`) and `_docopt_results` (one record per leaf:
kind, accumulator, default, name; `_DC_RECS`, `_DC_NAMES`) need, and keeps the tables. A parse whose
DOC is the same text as the last build skips straight to step 4 (`_DC_DOC` is the DOC built). This
is why `[options]` is filled before ARGV is read: Python does it after, but ARGV only adds options
that are not described, which `[options]` never takes.

ARGV changes the tables in one case: an unknown option is added to them (Python's `parse_argv` does
this), and that parse then fails to match. The tables would then know that option, so the next parse
would report "arguments do not match" instead of "unknown option". `__docopt_parse` compares `_DO_N`
with `_DC_DO_N` after reading ARGV and drops the cache when it grew; a malformed DOC is never cached.
One DOC is kept: a script that alternates between two usages rebuilds each time, which costs what a
parse cost before the cache.

### Data

Tables are `data.array.*`/`data.map.*` (see the comment at the top of `parse`): options (`_DO_*`, with maps from
each spelling and from each name to its entry), pattern nodes (`_DN`, one string per node: `R kids`,
`O kids`, `S kids` for `[options]`, `E kids`, `M kid`, and the leaves `A leaf`, `C leaf name`, `P leaf
nid`), leaves per name (`_DL_*`, Python's `fix_identities`) and the parsed ARGV values (`_DA`).

The matcher's state is two strings, not arrays, so that Either can save and restore it and the recursion
needs no copies of tables: `_M_L`, the arguments left, as ` N.a` (argument) and ` N.oNID` (option NID)
entries, and `_M_C`, what was collected, as ` LEAF:N` entries. The tags contain no white space or glob
characters, so finding the first argument (`*'.a '*`) or a given option (`*".o$nid "*`), removing it, and
counting what is left (`${_M_L//[!.]/}`) are parameter expansions, with no loop over ARGV.

The usage tokens are one string `_DT` (each token followed by a space); the current token is `${_DT%% *}`.
A space inside `<...>` (`<file name>`) is stored as the byte 0x01 in the token and turned back into a space in
the argument's name.

## Shell neutrality

`parse` is one file for every shell, written in the POSIX sh that dash accepts, plus `local`. It does
not test for a shell. What differs between shells comes from shlibs: `shlibs.compat` (bash-style word
splitting and silent repeated `local`), `data.array.*` for every indexed array, `data.map.*` for every
associative array, and `str.*` for the string operations that bash and zsh do faster natively:

| operation | call | bash / zsh variant |
|---|---|---|
| replace literal text (`${x//"a"/"b"}`) | `str.replaceallsub_fast VAR SUB REP` (status 1 when nothing was replaced, hence `\|\| :`) | one `${x//"SUB"/"REP"}` expansion |
| count the matcher's tag dots (`${x//[!.]/}` and `${#x}`) | `str.count "$_M_L" . VAR` | one `${1//"SUB"}` expansion |
| control bytes (`$'\n'`, `$'\t'`, `$'\001'`, `$'\002'`) | `str.chr` once at load time (`_DO_NL`, `_DO_TAB`, `_DP_SP`, `_DC_FS`) | none needed |

The first character of a short-option bundle is cut inline with `${s%"${s#?}"}`: POSIX, as cheap as
`${s:0:1}`, and run once per bundle. Everything else is syntax whose POSIX form costs about the same:
`[ ]` and `case` for `[[ ]]`, `$(( ))` for `(( ))`, `while` for C-style `for`, concatenation for `+=`.

It never indexes an array itself (`${a[i]}`, `a+=(...)`, `local -a`). `data.array.*` arrays are global
variables in `sh`, so the recursive functions (the grammar, `_docopt_mult`, `_dm`) keep their state in
locals and strings and only append to or read the tables.

History: the dash port first lived beside the bash/zsh file as `parse.sh` and `parse.bash`, with `parse`
a dispatcher. The POSIX file was measured 4-6% slower on a cached parse and 6-12% slower on a first
parse, with identical results and the full suite passing in bash, bash 3.2 and zsh, so it became the
only file; the replace and count steps moved into `str` with native variants (2026-11).

Gotchas met here:

- zsh: a word starting with `=` is a command lookup (`EQUALS`), so `${r//=1 /=2 }` fails ("2 not found");
  the replacement is a variable (`_DP_ONE`, `_DP_TWO`).
- `${x//pat/rep}` replacements differ between shells (`&` in bash 5.2+, quotes); `str.replaceallsub`
  quotes both SUB and REP, which is literal in bash 3.2, bash 5.3 and zsh (lib/str/DESIGN.md).
- `_docopt_option_text` and friends set `REPLY`: save it before calling another function.
- Case-insensitive matches (`usage:`, `options:`, `[default: `) are spelled-out `case` patterns, and
  "upper-case word" spells the letters out, since `[A-Z]` can match lower case outside the C locale and
  `str.lower` is a process in `sh`.
- `data.map` keys must not contain 0x1E or 0x1F, hence 0x01 for the space placeholder.

## `cmd`

Everything about running as a command except the parsing: `-V` (reads `lib/docopt/VERSION` when present),
help text, reading usage from stdin (`-h -`, `-s SEP`), and the code it prints. Its own options are
parsed by docopt, as `cmd.curl`'s are: `docopt.parse --var _docopt_cli_args` (with `DOCOPT_OPTIONS_FIRST=1`) against the
`# Usage:` block, then a `docopt.iter`/`docopt.next` walk that turns each option it set into a variable.
Options-first is what makes the `:` work: it is the first word that is neither an option nor an option's
value, so it ends cmd's options, and everything after it is `<argv>`, handed back whole (even `--debug` or
`-A`) and re-quoted with `str.squote` into the `"$@"` of the parse of the arguments. That is a second
docopt build per run (the cache keeps one DOC), about 20 to 60 ms on a busy Mac. A usage error in cmd's
own options is docopt's (status 64, `docopt: ...`): no Usage line allows `-A` with `-G` or `--no-declare`
without `-A`, so those are rejected by the usage text itself. One call is answered before the parse: `-h`,
`--help`, `-V` or `--version` as the only argument (docopt cannot make an option's value optional). The
older `-h=MSG` spellings are gone: `-h=x` is the value `=x`, as in Python docopt. The help is the `# Usage:`
comment block at the top of `cmd`, read by `docopt.read`, so that block must stay one unbroken run of
comment lines (a non-comment line ends it), and, being also cmd's own usage, it follows docopt's rules for
help text. It works only from `DOCOPT`, `DOCOPT_TYPE` and `DOCOPT_NAMES`:
bool and int values are printed bare, str quoted, None empty. The quoting is `str.squote`: always single
quotes, with an internal `'` written `'\''`. Output order is fixed: `_docopt_cli_sorted_keys` puts plain
keys and list elements first and `KEY,#` last, each in byte order, using `data.array.sort`, so all shells
print the same text. Names are mangled to valid variable names (`--dry-run` gives `dry_run`, `<name>`
gives `name`) unless `--no-mangle`.

The generated code is a shlibs contract, not native shell syntax: scalars are ordinary assignments,
lists are `data.array.isarray NAME || data.array.global NAME; data.array.fill NAME 'value' ...`
(`fill` needs an existing array; a caller that wants the list local declares it with
`data.array.local NAME` before the `eval`), and `-A` uses `data.map.ismap NAME || data.map.global NAME`,
`data.map.clear NAME` and `data.map.set NAME 'key' value`. `--no-declare` omits the map setup.
`eval "$output"` therefore gives the same result in dash, bash 3.2, bash 5 and zsh, with no native
arrays required of the caller.

`cmd` is a dispatcher like `parse`: it keeps the help block, then sources `cmd.bash` (bash/zsh) or
`cmd.sh` (sh). Both emit the same code and read the help block from the file named by
`_DOCOPT_BASH_HELP_FILE`. ksh93 runs `cmd.sh` too, but parses a dot script whole, so the imports at its
top would not reach its functions: `cmd` starts the loader itself and reads `cmd.sh` with
`__shlibs_source` (the rewrite of lib/shlibs/DESIGN.md, "ksh"), and `cmd.sh` skips loading when
`__shlibs_import` exists. Running it takes about 0.33 s in ksh93 (reading and rewriting its 100 or so
library files: about 0.1 s), against 0.17 s in bash on the same busy machine.

## Performance

Per parse of the Naval Fate usage on macOS (`test_perf` in parse.test.sh), before the cache: 13 ms in
bash 5.3, 16 ms in bash 3.2, 10 ms in zsh, 19 ms in `sh`. `sh` used to take 220 to 300 ms because the
portable `str.regex` runs `sed`; nothing here runs a process now. The same test now measures the cached
path (the DOC is constant) at 2.7 ms in bash 5.3, 8.5 ms in bash 3.2, 1.9 ms in zsh and 3.2 ms in
`sh`, so its budget is 50 ms. The 221 reference cases take about a second in each shell (they are all
different DOCs, so the cache does not help them). Running `lib/cmd/docopts` is 53-78 ms, dominated by
starting the shell and loading shlibs.

One POSIX `parse` against the former bash/zsh file (Naval Fate, macOS, best of three; a first parse
changes the DOC each time):

| shell | cached: old `.bash` / now | first parse: old `.bash` / now |
|---|---|---|
| bash 5.3 | 2.71 / 2.86 ms | 16.5 / 17.5 ms |
| bash 3.2 | 5.98 / 6.18 ms | 24.6 / 26.1 ms |
| zsh 5.9 | 1.78 / 1.87 ms | 11.6 / 12.8 ms |
| dash | (3.24 ms, the port) / 3.25 ms | (13.7 ms) / 13.8 ms |

The `str` calls save little over the port's own helpers (about 10 us a call against 12-14 us; a
function call and an `eval` cost more than the expansion), and a cached parse makes none of them. The
remaining 3-10% is the POSIX syntax spread over the whole matcher.

The cost is the `data.array.*`/`data.map.*` calls: about 35-47 us each in bash 5.1 on a Linux VM, against
2 us for a native array read, and a parse makes hundreds of them, more the more options DOC describes.
`cmd.curl`'s usage (30 options) took 72 ms a parse on that VM, of which about 60 ms depend on DOC
alone. With the cache (same VM, bash 5.1): Naval Fate 23 ms to 3.7 ms; `cmd.curl`'s usage 72 ms to
10-15 ms (matching about 6.5 ms, the results 4.5 ms, ARGV 3.3 ms). A first parse, or one after a
different DOC, still costs the whole build.

## Known bugs

None known. Not ported: docopt-ng's opt-in `more_magic` (spelling correction of mistyped options) and its
dot access to results (`args.verbose`), which have no shell equivalent. Not supported: brackets or `|`
inside `<...>`, which docopt-ng's tokenizer also mangles.

Tests: `test/unit/docopt`: `parse.test.sh` and `cli.test.sh` (helpers in `_usage.sh`), and
`testcases.test.sh`, which runs `_testcases.sh` and `_extracases.sh`, generated by `gen_testcases.py` from
docopt-ng's `testcases.docopt` (kept beside it, MIT license) and from `extracases.docopt`. All four run
under bash 5, bash 3.2, zsh and dash; the reference cases pass unchanged in all four.
