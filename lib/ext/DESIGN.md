# lib/ext: external tools

Libraries that call a program outside the shell (`date`, `perl`, `python3`, ...) and turn its answer
into a shlibs result.  One library per tool, named for the tool: `ext.date`, `ext.perl`,
`ext.python3`.  A topic library, `ext.time`, answers one question by asking whichever tool is
installed.  Prefer lib/time where the shell has its own clock: every `ext` call starts a process
(about 3 ms for `date`, 6 ms for `perl`, 30 ms or more for `python3`, measured on macOS).

## Convention for a tool library

| name | meaning |
|---|---|
| `ext.TOOL.avail` | status 0 when the tool is on `PATH`, else 1; prints nothing, starts no process (`command -v`) |
| `ext.TOOL.FUNC [ARGS] [OUTVAR]` | the same function name and arguments in every tool library that can do it |

`avail` only looks the command up; it does not run it.  So `avail` can be true for a tool that does
not work (the macOS `/usr/bin/python3` stub without the Command Line Tools), and a topic library must
treat a failing `FUNC` as "this tool cannot answer".

Every `FUNC` returns status 0 on success, 1 when the tool is missing, fails or prints something that
is not the expected value (OUTVAR is then set empty, and nothing is printed), and 2 for a bad OUTVAR
name.

## ext.time

| function | meaning |
|---|---|
| `ext.time.now [PRECISION [OUTVAR]]` | time since the epoch; PRECISION is `sec` (the default, also for `""`), `millis` or `micro` |
| `ext.time.now_sec [OUTVAR]` | seconds: alias of `ext.time.now sec` |
| `ext.time.now_millis [OUTVAR]` | milliseconds: alias of `ext.time.now millis` |
| `ext.time.now_micro [OUTVAR]` | microseconds: alias of `ext.time.now micro` |

`ext.time.now` tries `date`, then `python3`, then `perl`.  A tool is used when `ext.TOOL.avail`
passes and `ext.TOOL.now_PRECISION` succeeds; otherwise the next one is tried.  A tool that answers
ends the search, so the later tools are never started.  Status 1 when none gave a number, 2 for an
unknown PRECISION or a bad OUTVAR.  With one argument that argument is the PRECISION, so a variable
for the default precision is `ext.time.now sec VAR` (or `ext.time.now_sec VAR`).

`now_sec`, `now_millis` and `now_micro` are not functions.  Their files set
`SHLIBS_ALIAS='__ext_time_now sec'` (and `millis`, `micro`), so the loader makes the alias
`ext.time.now_sec` expand to `__ext_time_now sec` and a call goes straight to `ext.time.now` with the
precision filled in, with no wrapper function in between.

## Tool libraries and functions

| library | `avail` | `now_sec` runs | `now_millis` runs | `now_micro` runs |
|---|---|---|---|---|
| `ext.date` | `command -v date` | `date +%s` | `date +%s%3N` | `date +%s%6N` |
| `ext.python3` | `command -v python3` | `python3 -c 'import time; print(int(time.time()))'` | `... int(time.time() * 1000)` | `... int(time.time() * 1000000)` |
| `ext.perl` | `command -v perl` | `perl -e 'print time'` (core `time`, no module) | `perl -MTime::HiRes=time -e 'printf "%d", time * 1000'` | `... time * 1000000` |

`%3N` and `%6N` are GNU `date` extensions.  BSD/macOS `date` prints a literal `N` (`17958173313N`),
which is not a number, so `ext.date.now_millis` and `now_micro` fail there and `ext.time.now` moves
on.  `Time::HiRes` has been a core perl module since 5.8.  The perl and python3 millis and micro values
go through a double: about 1.8e15 for micro is below 2**53, so they are exact to the microsecond.

## Files

Every file is the portable default (no extension); nothing here needs a per-shell variant.
`lib/ext/TOOL/__init` imports the library's modules.  `lib/ext/time/now` imports the `avail` and the
three `now_*` of the three tools by name, and is the only file with the tool loop;
`lib/ext/time/now_sec`, `now_millis` and `now_micro` import `ext.time.now` and set `SHLIBS_ALIAS`.

## Decisions

- The priority order (date, python3, perl) is fixed in the code of `ext.time.now`, not a setting.
  The loop builds the function names and calls them with `eval` (a dotted function name cannot be
  called directly in dash, and the alias only exists for code read after it is made, so a built name
  cannot be an alias).  That `eval` costs a few microseconds a call, against a process of 3 ms or
  more; one loop replaces three copies of the same `if`/`elif` chain, one per precision.
- The value is checked with `str.isdigit` before it is returned, so an error message or a banner
  printed to stdout by a tool (or BSD `date`'s literal `N`) is never passed on as a time.
- `date` is first because it is the fastest to start, and where it can do the precision it answers.
  The order python3 before perl was chosen by the owner; perl starts faster (6 ms against 30 ms or
  more), so swap `python3` and `perl` in the loop of `ext.time.now` (and the order tests) if speed
  should decide.  It matters most for `millis` and `micro` on macOS, where `date` always fails first.
- `now_sec`, `now_millis` and `now_micro` are `SHLIBS_ALIAS` rows, not wrapper functions: they save
  one function call a call.  That is small next to the process, so the gain is small; the reason is
  that nothing is left to maintain in them.
- A bad PRECISION is status 2 (a usage error, like a bad OUTVAR), not 1, so 1 still means only "no
  tool gave a number".
- `avail` is not cached: `command -v` costs a few microseconds, and a cache would go stale when
  `PATH` changes (and would make the tests that set `PATH` meaningless).

## Gotchas

- macOS `python3` without the Command Line Tools: `avail` is true, the call fails (and may offer to
  install the tools).  For `sec`, `date` comes first, so `ext.time.now` never gets that far on macOS.
  For `millis` and `micro` it does: `date` fails, and the stub python3 is tried before perl.
- A failing tool is not free: on macOS, `ext.time.now micro` starts `date` (3 ms, wasted) and then
  python3 (30 ms), about 35 ms in all.
- `ext/python`, `ext/dd`, `ext/od` and `ext/openssl` are earlier, unfinished directories (empty or
  stub files) and are not part of this design.

## Tests

`test/unit/ext/<tool>/avail.test.sh` and `test/unit/ext/<tool>/now_sec.test.sh` for the tools;
`test/unit/ext/time/now.test.sh` (precision, default, dispatch to the right tool function, a tool
that cannot do the precision, bad precision and OUTVAR) and `now_sec`, `now_millis` and
`now_micro` `.test.sh` beside it (the order and fall-through of the tools for each precision, through
the alias), each with a `test_perf`.  The tests that need a particular tool missing, failing or
answering differently put stub scripts in `$TEST_DIR/bin` and set `PATH` to that directory, calling the
functions directly (the framework's `run` needs `cat`) and restoring `PATH` before asserting.  The
tests of the real tools return early when the tool is not installed.  The harness takes one module per
`# import:` line, so a test of `ext.time.now_millis` that also calls `now_sec` has two.

`ext.date`, `ext.python3` and `ext.perl` have no test of their own for `now_millis` or `now_micro`
yet: they are covered only through `ext.time.*`, with stubs, and by the real-tool tests there.

```sh
test/run.sh ext
test/run.sh -v -s bash ext.time.now
```

The `test_perf` budgets are estimates (100 us for `avail`, 25 ms for a `date` or `perl` process, 250
ms for `python3`, 150 ms for `ext.time.now_millis` and `now_micro`, which on macOS run a failing `date`
and then `python3`): run `test/run.sh -v ext` and lower them to about four times the measured figures.
Measured on macOS, bash 5: `ext.time.now sec` 2 to 5 ms, `now_millis` and `now_micro` 30 to 50 ms.

## Known bugs

None known.
