<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data

`data` is the data containers (`data.array`, `data.map`, `data.list`, `data.sequence`), byte values
(`data.bytes`), each with its own DESIGN.md in its directory, and `data.heredoc`, a function of its own
(below). `shlibs.import data` imports them all.

## API

| function | meaning |
|---|---|
| `data.heredoc [--code] [OUTVAR]` | read a here-document (standard input, to its end) into OUTVAR, or print it. The text is the lines joined by newlines, the last line's own newline not kept, so printing it gives the here-document back; blank lines, leading blanks, backslashes and quotes kept. `--code`: the text is shell code a caller will `eval` inside its function; a line that starts with `local`, or a text that does not parse, is refused. Status 0 a text; 1 an empty text (OUTVAR emptied); 2 more than one OUTVAR, a bad name, standard input a terminal, or a text refused as code (OUTVAR left alone) |

## `data.heredoc`

```sh
data.heredoc usage <<'EOF'
Usage: prog [options] FILE
EOF

data.heredoc --code body || return 2   # how data.array.each and data.map.each read a loop body
```

It began as the part of `data.array.each` that reads a loop body ("The body" in
`lib/data/array/DESIGN.md`), and is public so that `data.map.each` shares it through a public name
rather than a private `__` helper, and so that other callers can read a here-document into a variable
without `$(cat)`, which starts a subshell and an external command.

- **The text.** A `while IFS= read -r line || [ -n "$line" ]` loop, in every shell: `IFS` empty keeps
  leading and trailing blanks, `-r` keeps backslashes, and the `|| [ -n ]` reads a last line that has no
  newline (standard input that is not a here-document). The lines are joined with newlines and the last
  line's own newline is dropped, as `$(...)` would drop it, but only that one: blank lines at the end
  stay (`$(...)` drops them all). `data.heredoc` with no OUTVAR prints the text and a newline
  (`shlibs.retvar`), which is the here-document again. Quote the delimiter (`<<'EOF'`) for the text as
  written; unquoted, the shell expands it before `data.heredoc` reads it, and nothing can tell.
- **Status.** 1 for an empty text, OUTVAR emptied, GUIDE.md's "no result": an empty here-document,
  one blank line, or standard input already at its end (`</dev/null`). 2 for usage: more than one
  OUTVAR (`--code` is the only option, and only first), a bad name, standard input a terminal (no
  here-document: it does not wait for typed input; `[ -t 0 ]`), and a text `--code` refuses. The
  each functions treat 1 as a usage error too: an empty loop body is a mistake there.
- **`--code`** is for text that a caller runs with `eval` inside one of its own functions, as the each
  functions run a body for every element. Such code runs in the caller's scope, so its `local` would be
  the caller's: kept from one run to the next in bash, zsh and dash, and a global in ksh93, whose loader
  rewrites only the `local` lines of the files it reads and leaves here-document text alone
  (lib/shlibs/DESIGN.md, "ksh"). A line that starts with `local` (after blanks) is refused; one later in
  a line (`if ...; then local x; fi`) is not seen. The text must also parse: an `eval` of text that does
  not parse ends a dash script (and bash's in POSIX mode), `eval` being a special builtin, and a caller
  cannot catch that. So `--code` parses it first in a subshell, as the body of a throwaway function
  `__data_heredoc_chk`, defined there and never run (nothing in the text runs; the tests check this).
- **The subshell is a documented exception to GUIDE.md's rule against subshells**: one a call, not one
  a line or an element, and only with `--code`. It is the cost of telling a caller "this does not
  parse" instead of ending the script: 517 to 843 us where the shell forks (dash, bash, zsh), 60 us in
  ksh93, which does not fork for it.
- **One file for every shell.** A line-at-a-time `read` is slow on a large text (dash reads a pipe a
  byte at a time, and a here-document may be a pipe), but a loop body or a usage text is a few lines.
  bash, zsh and ksh93 could read the whole text with one `read -r -d ''`; it has not been measured to be
  worth a second file (AGENTS.md).

Figures from `test/run.sh -v data.heredoc` (a three-line here-document, us per call): 79 in bash 5.3, 209
in bash 3.2, 213 in zsh, 47 in dash, 179 in ksh93; with `--code` 778, 835, 843, 517 and 238.

## Tests

`test/unit/data/heredoc.test.sh` (all shells): the text kept as written (leading and trailing blanks,
tabs, backslashes, quotes, `$(...)` and backquotes not run), blank lines at the end kept, printing, a
last line without a newline, the empty cases (status 1), `local` as text without `--code`, `--code`
accepting code and refusing a `local` line or a text that does not parse (without running it), bad
arguments, nothing left behind, and two performance tests.
