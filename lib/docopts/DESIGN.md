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
`Options:` section into the tables `_DO_NAMES`, `_DO_ALIASES`, `_DO_TAKES`, `_DO_DEFAULTS`, `_DO_REPEAT`;
`_docopt_read_usage` extracts the usage patterns; `_docopt_expand_pattern` expands optional groups,
alternatives and parentheses into a list of flat candidate patterns; `_docopt_add_implicit_options` handles
`[options]`; the maps `DOCOPT_ARG_KEYS` and `DOCOPT_ARG_REPEAT` record which keys are positional or
repeated; `_docopt_parse_argv` sorts `ARGV` into options and positionals; `_docopt_try_candidate` tries each
candidate in turn and the first that matches wins. Exit status 64 (with `docopt: ...` on stderr) when
nothing matches or there is no `Usage:` section.

Variables the caller may set (usually as locals): `DOCOPT_OPTIONS_FIRST=1` (the first positional ends
option parsing), `DOCOPT_NO_HELP=1`, `DOCOPT_VERSION=TEXT` (enables `--version`), `DOCOPT_CLI_MODE=1` (return
instead of printing and exiting: `DOCOPT_HELP_REQUESTED`, `DOCOPT_HELP_OUTPUT`, `DOCOPT_VERSION_REQUESTED`).
`cmd` also reads the option tables, `_docopt_option_index`, `DOCOPT_ARG_KEYS`, `DOCOPT_ARG_REPEAT` and
`DOCOPT_SEEN`.

## Shell neutrality

`parse` has no shell tests and no shell-only syntax. What differs between shells comes from shlibs:
`shlibs.compat` (bash-style 0-based arrays, word splitting and silent repeated `local`; a plain call
in bash, options set in `compat.zsh`), `map.*` for every associative array, `str.regex` instead of
`BASH_REMATCH`, and `str.words`. Its own indexed tables (`_DO_NAMES`, tokens, ...) are native arrays that
it indexes directly: that is the one shell-specific assumption, and it is why docopt needs a shell with
native indexed arrays (bash, bash 3, zsh) and cannot run in dash. Arrays that come back from shlibs
(`str.words`, via `_docopt_keys`) are `array.*` arrays, which are native in those three shells. A guard,
`_DOCOPT_LOADED`, makes sourcing `parse` a second time a no-op.

## `cmd`

Everything about running as a command: the option parsing, `-V` (reads `lib/docopts/VERSION` when present),
help text, reading usage from stdin (`-h -`, `-s SEP`), and the code it prints. The help is the `# Usage:`
comment block at the top of `cmd`, read by `docopts.read`, so that block must stay one unbroken run of
comment lines (a non-comment line ends it). Output order is fixed: `_docopt_cli_sorted_keys` puts plain keys
first and `KEY,#` counts last, each in byte order, using `array.sort`, so all shells print the same text.
Names are mangled to valid variable names (`--dry-run` gives `dry_run`, `<name>` gives `name`) unless
`--no-mangle`.

## Performance

About 50 ms per parse in bash 5, 38 ms in zsh and 68 ms in bash 3.2 (a small usage text, measured with 30
parses in one process; the cost is mostly pattern expansion and the map calls). On bash 3 each `map.*` call
is the variable emulation and `str.regex` is the native `.bash3` version; the portable `str.regex` (sed)
would add about 3 ms per call, which is why bash 3 has its own `.bash3` files for `str.regex` and `str.words`.

## Known bugs (marked `xfail_on` in test/unit/docopts)

`docopts.docopts` reads `$DOCOPT_READ`, which `docopts.read` never sets, and prints debug text.

Tests: `test/unit/docopts` (`parse.test.sh`, `cli.test.sh`, helpers in `_usage.sh`).
