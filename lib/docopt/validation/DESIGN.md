<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/docopt/validation: formats for a docopt parse's values

A command registers a format for each option or argument it wants checked, then checks each one as it
processes the parse: the checks live in one place, with one set of messages, instead of a test per
option in the command. docopt's specification (the usage text) is unchanged: as the docopt authors leave
validation to a separate library (Python's `schema`), this works beside `docopt.parse`, on the maps it
fills and with its key names (`--max-time`, `<url>`).

```sh
shlibs.import docopt docopt.validation

data.map.local spec
docopt.validation.add spec --max-time unumber
docopt.validation.add spec --cookie 'glob:*=*' file        # alternatives: a cookie string, or a pathname
docopt.validation.add spec --data fn:my_check_data

docopt.parse --var args "$doc" "$@" || exit 2
docopt.validation.checkall spec args key msg
case $? in 1) echo "usage: $key: $msg"; exit 2 ;; 3) echo "$msg"; exit 1 ;; esac
```

| function | |
|---|---|
| `docopt.validation.add SPEC KEY FORMAT [FORMAT...]` | register KEY's formats in SPEC; several are alternatives, tried in order; adding KEY again replaces them; status 2 for an unknown format, a format with a newline, no format, an empty KEY or a SPEC that is not a map |
| `docopt.validation.check SPEC ARGS KEY [MSGVAR]` | check every value ARGS has for KEY (each element of a list): 0 valid, 1 a value matches none of KEY's formats, 3 a file format failed at the file, 2 bad arguments; with 1 and 3, MSGVAR says why (the last format's reason) |
| `docopt.validation.checkall SPEC ARGS KEYVAR [MSGVAR]` | check every key in ARGS (usage order, from `ARGS_NAMES`); 0 when all match, else the first failing key in KEYVAR and its reason in MSGVAR, with that key's 1 or 3 status; 2 for bad arguments |

Formats:

| format | a value matches when | fails with |
|---|---|---|
| a lib/validate predicate (`integer`, `uinteger`, `number`, `unumber`, `port`, `bool`, `url`, `uri`, `hostname`, `ip`, `email`, `uuid`, `hex`, `path` ...) | `validate.NAME VALUE` is 0 | 1, `expected a non-negative number: abc` |
| `str` | it is not empty | 1, `blank argument where content is expected` (curl's words) |
| `enum:A\|B\|C` | it is one of them | 1, `expected one of A, B, C: x` |
| `glob:PATTERN` | `str.match VALUE PATTERN` (the whole value; no process) | 1 |
| `regex:ERE` | `regex.match VALUE '^(ERE)$'` (native in bash and zsh, awk in sh) | 1 |
| `file` | a pathname, `validate.path`: the text only, the file need not exist | 1 |
| `infile` | `-` (stdin), or a file that exists, is readable and is not a directory | 3, `cannot open F: no such file`, `F is a directory`, `cannot read F: permission denied` |
| `outfile` | `-` (stdout), or a file that can be written: the file is writable, or it does not exist and its directory is; nothing is created | 3, `cannot write F: no such directory D`, `F is a directory`, `... permission denied` |
| `fn:FUNCTION` | `FUNCTION VALUE MSGVAR` returns 0 | its 1 or 3, with its message |

## Decisions

- **The registry is the caller's map.** docopt.validation keeps nothing between calls: SPEC is a
  `data.map.local` (or global) map the command makes, so a command that keeps no state (cmd.curl)
  still keeps none. A KEY's formats are stored in SPEC as one value, one format per line, which is why
  a format cannot hold a newline.
- **Text checks are lib/validate's.** A predicate format is `validate.NAME`, called through `eval` so
  its alias is expanded (`add` accepts a name only when that alias exists, and only letters and
  digits, so nothing else reaches the `eval`). docopt.validation has no number or URL parser of its
  own; lib/validate gained `uinteger`, `unumber` and `path` for it.
- **Alternatives, not conjunctions.** Several formats for one KEY mean "any of these": a value has one
  meaning at a time (curl's `-b` is a cookie string or a file). They are separate arguments, never one
  comma-separated word, because a pattern can hold a comma. With none matching, the last format's
  status and message are reported, so the most helpful one goes last.
- **1 and 3 are kept apart** so each command maps them to its own statuses: for curl a value of the
  wrong form is a usage error (2) and a data file it cannot read is 26.
- **`file` and `infile` differ on purpose.** `file` is a pathname, `infile` a file that is there to
  read. A command that, like curl, opens a file only when the transfer needs it (`--cacert`, `-b`)
  registers `file`; a format stricter than the command's own parse would fail where it succeeds.
- **What is checked.** Values of type `str` (an option's value, an argument), and each element of a
  `list`. A flag, a count, and an option that was not given have nothing to check. A KEY with no
  format is not checked: docopt has already seen to it that an option taking a value got one, and
  whether a blank value is allowed differs between options (curl refuses `-o ''`, accepts `-w ''`).
- **Messages leave KEY out** (`expected a non-negative number: abc`): the command adds it in its own
  form (`cmd.curl: option --max-time: ...`).
- **Locals, not globals.** The format matcher (`_format`) reports its reason in `__dvm_msg`, which
  `check` declares `local`; the shells' dynamic scope lets the matcher set it.

## Files

| file | |
|---|---|
| `add`, `check`, `checkall` | the public functions |
| `_format` | the formats: `__docopt_validation_known` (for `add`), `__docopt_validation_match` (for `check`) |
| `__init__` | imports `add`, `check` and `checkall` |

Tests: `test/unit/docopt/validation/` (add, check, checkall: every format, alternatives, lists, statuses 1 and 3,
outfile creating nothing, wrong arguments, test_perf).
