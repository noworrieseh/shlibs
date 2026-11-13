# lib/docopts: docopt argument parsing

A pure-shell implementation of docopt: it parses `ARGV` against usage text and stores the result in the
map `DOCOPT`. It never runs the external `docopts` program.

## Files

| file | what it is |
|---|---|
| `parse` | the parser, a library (`shlibs.import docopts`; `docopts.parse USAGE [ARG...]`, also `docopt_parse`, and `docopt_parse_options_first`). Run directly it prints a message and exits 2 |
| `cmd` | the docopts-compatible command (`cmd -h USAGE : ARGS`, `-A NAME`, `-G PREFIX`, `-V`, `--debug`, `-O`, `-H`, `-s SEP`, `--no-declare`, `--no-mangle`); it loads shlibs itself, so it can be run as `lib/docopts/cmd` |
| `read` | `docopts.read FILE`: prints the first comment block that starts with `# Usage:` and ends at the first empty line, with one level of `#` removed |
| `docopts` | `docopts.docopts FILE [ARG...]`: read the usage from FILE and parse (see Known bugs) |
| `__init__` | imports `read`, `parse`, `docopts` |

## Results

`DOCOPT` is a `lib/map` map; read it with `map.get DOCOPT KEY OUTVAR` (where `DOCOPT` is native, bash 4.3+
and zsh, `${DOCOPT[KEY]}` also works, but portable code does not use it). Keys: commands and flags are
`true`/`false`; an option that takes a value is its value (or its default); `<arg>` is its value; a
repeated element has `KEY,#` (the count) and `KEY,0`, `KEY,1`, ...

## How `parse` works

`docopt_parse` runs `_docopt_parse` through `shlibs.compat`. Steps: `_docopt_read_options` reads the
`Options:` section into the option table (the `array.*` arrays `_DO_NAMES`, `_DO_ALIASES`, `_DO_TAKES`,
`_DO_DEFAULTS`, `_DO_REPEAT`, one entry per option, added by `_docopt_add_option`, which also records every
spelling in the map `_DO_INDEX`, so `_docopt_option_index` is one map lookup and `_docopt_opt IDX` reads an
entry); `_docopt_read_usage` extracts the usage patterns; `_docopt_expand_pattern` expands optional groups,
alternatives and parentheses into a list of flat candidate patterns (`_DO_PATTERNS`);
`_docopt_add_implicit_options` handles options that appear only in Usage and `[options]`; the maps
`DOCOPT_ARG_KEYS` and `DOCOPT_ARG_REPEAT` record which keys are positional or repeated;
`_docopt_parse_argv` sorts `ARGV` into options and positionals (`DOCOPT_POSITIONALS`);
`_docopt_try_candidate` tries each candidate in turn and the first that matches wins. Exit status 64 (with
`docopt: ...` on stderr) when nothing matches or there is no `Usage:` section.

`_docopt_tokenize_pattern` returns a pattern's tokens as one space-separated string in `REPLY`, not an
array: a token never contains white space, so the loops walk the tokens as positional parameters
(`set -f; set -- $REPLY`, then `shift`, with `$2`/`$3` as look-ahead). That needs no array, and is native
speed in every shell; `_docopt_parse` needs its own `"$@"`, so its token loops are separate functions
(`_docopt_note_args`, `_docopt_default_args`) called by `_docopt_each_pattern`.

Variables the caller may set (usually as locals): `DOCOPT_OPTIONS_FIRST=1` (the first positional ends
option parsing), `DOCOPT_NO_HELP=1`, `DOCOPT_VERSION=TEXT` (enables `--version`), `DOCOPT_CLI_MODE=1` (return
instead of printing and exiting: `DOCOPT_HELP_REQUESTED`, `DOCOPT_HELP_OUTPUT`, `DOCOPT_VERSION_REQUESTED`).
`cmd` also reads the option table (through `_docopt_option_index` and `_docopt_opt`), `DOCOPT_ARG_KEYS`,
`DOCOPT_ARG_REPEAT` and `DOCOPT_SEEN`.

## Shell neutrality

`parse` has no shell tests. What differs between shells comes from shlibs: `shlibs.compat` (bash-style
word splitting and silent repeated `local`; a plain call in bash, options set in `compat.zsh`), `array.*`
for every indexed array, `map.*` for every associative array, `str.regex` instead of `BASH_REMATCH`, and
`str.words`. It never indexes an array itself (`${a[i]}`, `a+=(...)`, `local -a`): `array.*` arrays are
native in bash and zsh but ordinary variables in `sh`, so code that reads them directly breaks in `sh`
(that was the bug when `sh` became a target). `array.*` arrays are global variables in `sh`, so
`_docopt_expand_pattern`, which recurses in the current shell, keeps its lists of alternatives in
newline-separated local strings instead. Process substitution (`<(...)`) is not used: bash turns it off in
POSIX mode, so `_docopt_expand_each` reads from a here-document. The code is still bash-style otherwise
(`[[ ]]`, `(( ))`, `${x:i:n}`, `local`): it runs in bash, bash 3, zsh and bash's POSIX mode (`sh`), not
yet in dash. A guard, `_DOCOPT_LOADED`, makes sourcing `parse` a second time a no-op.

## `cmd`

Everything about running as a command: the option parsing, `-V` (reads `lib/docopts/VERSION` when present),
help text, reading usage from stdin (`-h -`, `-s SEP`), and the code it prints. The help is the `# Usage:`
comment block at the top of `cmd`, read by `docopts.read`, so that block must stay one unbroken run of
comment lines (a non-comment line ends it). Output order is fixed: `_docopt_cli_sorted_keys` puts plain keys
first and `KEY,#` counts last, each in byte order, using `array.sort`, so all shells print the same text.
Names are mangled to valid variable names (`--dry-run` gives `dry_run`, `<name>` gives `name`) unless
`--no-mangle`.

## Performance

Per parse of the Naval Fate usage on macOS (20 parses in one process): 37 ms in bash 5.3, 45 ms in bash 3.2,
28 ms in zsh, about 300 ms in `sh`. Moving the tables to `array.*` cost nothing measurable: the alias index
and the token strings saved as much as the `array.*` calls added (before: 36, 47 and 30 ms). In `sh` the
cost is mostly the portable `str.regex`, one `sed` process per call (about 3 ms) in `_docopt_read_options`,
`_docopt_read_usage` and `_docopt_expand_pattern`; the per-token check in `_docopt_tokenize_pattern` is a
`case` pattern for that reason (with the letters spelled out, since `[A-Z]` can match lower case outside the
C locale). bash 3 has its own `.bash3` files for `str.regex` and `str.words` for the same reason.

## Known bugs (marked `xfail_on` in test/unit/docopts)

`docopts.docopts` reads `$DOCOPT_READ`, which `docopts.read` never sets, and prints debug text.

Tests: `test/unit/docopts` (`parse.test.sh`, `cli.test.sh`, helpers in `_usage.sh`).
