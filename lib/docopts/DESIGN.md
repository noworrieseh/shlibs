# lib/docopts: docopt argument parsing

A pure-shell implementation of docopt: it parses `ARGV` against a docopt help text and stores the result
in the map `DOCOPT`. It never runs a process (not the external `docopts` program, not `sed`).

**It matches Python docopt.** The reference is the Python implementation at github.com/docopt/docopt
(master; docopt-ng behaves the same), and its language-agnostic test suite, `testcases.docopt` (175 cases),
runs as a unit test in every shell (`test/unit/docopts/testcases.test.sh`). Where this file and Python
docopt disagree, Python docopt is right. Master differs from the 0.6.2 release on PyPI in one way that
matters: option descriptions are read only from `options:` sections (0.6.2 took any line starting with
`-`). Master's own `docopt.py` has a regression in that code (`r'\n' + s`); the test suite is what counts.

## Files

| file | what it is |
|---|---|
| `parse` | the parser, a library (`shlibs.import docopts`; `docopts.parse DOC [ARG...]`, also `docopt_parse`, and `docopt_parse_options_first`). Run directly it prints a message and exits 2 |
| `cmd` | the docopts-compatible command (`cmd -h USAGE : ARGS`, `-A NAME`, `-G PREFIX`, `-V`, `--debug`, `-O`, `-H`, `-s SEP`, `--no-declare`, `--no-mangle`); it loads shlibs itself, so it can be run as `lib/docopts/cmd` |
| `read` | `docopts.read FILE`: prints the first comment block that starts with `# Usage:` and ends at the first empty line, with one level of `#` removed |
| `__init__` | imports `read` and `parse` |

## Results

What Python's `docopt()` returns, in three variables (all cleared by every parse):

| variable | what |
|---|---|
| `DOCOPT` (map) | the values: `true`/`false`, a count, a string, or an empty string for None; a list is `KEY,#` (its length) and `KEY,0`, `KEY,1`, ... |
| `DOCOPT_TYPE` (map) | the Python type of each KEY: `bool`, `int`, `str`, `none` or `list` (only KEY, not `KEY,#`) |
| `DOCOPT_NAMES` (`array.*` array) | the KEYs, in Usage order. Iterate this, not `map.keys`, which splits keys with white space (`<input file>`) |

Read a value with `map.get DOCOPT KEY OUTVAR`. The keys are exactly Python's: the options, arguments and
commands of Usage, plus the `options:` options that `[options]` stands for. An option that is only in an
`options:` section, with no `[options]` in Usage, is not in the result (and is an error if given).
Types follow Python: a flag or a command is a bool, or an int count when it can repeat; an option that takes a
value is its value, its `[default: ...]`, or None; `<arg>` and `ARG` are a str or None; anything that can
repeat and takes a value is a list (a repeated option's default is split into words).

Exit status 64, with `docopt: MESSAGE` on stderr: the arguments do not match (Python's `DocoptExit`), or the
help text is malformed (Python's `DocoptLanguageError`: no or several `usage:` sections, an unmatched
bracket, ...). Variables the caller may set (usually as locals): `DOCOPT_OPTIONS_FIRST=1`, `DOCOPT_NO_HELP=1`
(Python's `help=False`; also turns off `--version`), `DOCOPT_VERSION=TEXT` (Python's `version`),
`DOCOPT_CLI_MODE=1` (return instead of printing and exiting: `DOCOPT_HELP_REQUESTED`, `DOCOPT_HELP_OUTPUT`,
`DOCOPT_VERSION_REQUESTED`). Help prints the whole help text, as Python does.

## How `parse` works

It is a port of `docopt.py`, function for function; the comments name the Python function each part
follows. `docopt_parse` runs `_docopt_parse` through `shlibs.compat`:

1. **Sections** (`_docopt_sections`, Python's `parse_section`): a line containing `usage:` or `options:`
   (any case) and the lines after it that start with a space or a tab. Exactly one `usage:` section.
2. **Options** (`_docopt_option_section`, `_docopt_option_text`: `parse_defaults`, `Option.parse`): in each
   `options:` section an option starts at a line whose first non-blank is `-`; following lines up to the
   next option are its description, so wrapped descriptions and their `[default: x]` work.
3. **Usage** (`_docopt_formal`, `_docopt_tokenize_pattern`, `_dp_expr`/`_dp_seq`/`_dp_atom`/`_dp_long`/
   `_dp_shorts`): every appearance of the program name starts an alternative, then a recursive-descent parse
   builds the pattern tree. An option in Usage that no `options:` section describes is added to the option
   table: a flag unless written `--opt=<v>`, so in `-t <y>` the `<y>` is an argument.
4. **ARGV** (`_docopt_parse_argv`): `--` and everything after it are arguments (a `[--]` in Usage is a
   command that matches it), long options may be abbreviated to a unique prefix, unknown options are kept
   (they then fail to match).
5. `[options]` gets the `options:` options not elsewhere in Usage; `-h`/`--help` and `--version` are acted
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

### Data

Tables are `array.*`/`map.*` (see the comment at the top of `parse`): options (`_DO_*`, with maps from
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

`parse` has no shell tests. What differs between shells comes from shlibs: `shlibs.compat` (bash-style
word splitting and silent repeated `local`; a plain call in bash, options set in `compat.zsh`), `array.*`
for every indexed array and `map.*` for every associative array. It never indexes an array itself
(`${a[i]}`, `a+=(...)`, `local -a`): `array.*` arrays are ordinary variables in `sh`. `array.*` arrays
are global variables in `sh`, so the recursive functions (the grammar, `_docopt_mult`, `_dm`) keep their
state in locals and strings and only append to or read the tables. The code is bash-style otherwise
(`[[ ]]`, `(( ))`, `${x:i:n}`, `${x//a/b}`, `local`): it runs in bash, bash 3, zsh and bash's POSIX mode
(`sh`), not yet in dash. A guard, `_DOCOPT_LOADED`, makes sourcing `parse` a second time a no-op.

Gotchas met here:

- zsh: a word starting with `=` is a command lookup (`EQUALS`), so `${r//=1 /=2 }` fails ("2 not found");
  the replacement is a variable (`_DP_ONE`, `_DP_TWO`).
- Quotes in a `${x//pat/rep}` replacement are not removed the same way in every bash version: replacements
  are variables (`_DP_LB` and the like), patterns are quoted.
- Case-insensitive matches (`usage:`, `options:`, `[default: `) are spelled-out `case` patterns, and
  "upper-case word" spells the letters out, since `[A-Z]` can match lower case outside the C locale and
  `str.lower` is a process in `sh`.
- `lib/map` keys must not contain 0x1E or 0x1F, hence 0x01 for the space placeholder.

## `cmd`

Everything about running as a command: the option parsing, `-V` (reads `lib/docopts/VERSION` when present),
help text, reading usage from stdin (`-h -`, `-s SEP`), and the code it prints. The help is the `# Usage:`
comment block at the top of `cmd`, read by `docopts.read`, so that block must stay one unbroken run of
comment lines (a non-comment line ends it). It works only from `DOCOPT`, `DOCOPT_TYPE` and `DOCOPT_NAMES`:
bool and int values are printed bare, str quoted, None empty, lists as arrays (`-A`: `KEY,N` and `KEY,#`).
Output order is fixed: `_docopt_cli_sorted_keys` puts plain keys and list elements first and `KEY,#` last,
each in byte order, using `array.sort`, so all shells print the same text. Names are mangled to valid
variable names (`--dry-run` gives `dry_run`, `<name>` gives `name`) unless `--no-mangle`.

## Performance

Per parse of the Naval Fate usage on macOS (`test_perf` in parse.test.sh): 13 ms in bash 5.3, 16 ms in
bash 3.2, 10 ms in zsh, 19 ms in `sh`. `sh` used to take 220 to 300 ms because the portable `str.regex`
runs `sed`; nothing here runs a process now. The 175 reference cases take about a second in each shell.

## Known bugs

None known. Not supported, as in Python docopt's own limits: brackets or `|` inside `<...>` (Python's
tokenizer also splits those).

Tests: `test/unit/docopts`: `parse.test.sh` and `cli.test.sh` (helpers in `_usage.sh`), and
`testcases.test.sh`, which runs `_testcases.sh`, generated from docopt's `testcases.docopt` (kept beside it,
MIT license) by `gen_testcases.py`.
