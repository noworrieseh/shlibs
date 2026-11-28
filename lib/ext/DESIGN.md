# lib/ext: external tools

Libraries that call a program outside the shell (`date`, `perl`, `python3`, `nc`, `ncat`, `socat`) and turn its
answer into a shlibs result.  One library per tool, named for the tool: `ext.date`, `ext.perl`,
`ext.python3`, `ext.nc`, `ext.ncat`, `ext.socat`.  A topic library answers one question by asking whichever
tool is installed and gives the same answers: `ext.time` for time, `ext.tcp` for a connector command.

**The rule:** no file in lib outside lib/ext starts `date`, `perl` or `python3` to read, format, convert or parse
a time, or `nc`, `ncat` or `socat` to connect.  `test/unit/ext/external_time_tools.test.sh` and
`external_tcp_tools.test.sh` scan lib for it (the allow-lists are empty; `lib/server.sh`, a test server that
runs `python3 -m http.server`, is exempt from the time scan).

Prefer lib/time where the shell has its own clock: every `ext` call starts a process (about 2 ms for `date`,
4 ms for `perl`, 28 ms for `python3`, measured on macOS).

## Convention for a tool library

| name | meaning |
|---|---|
| `ext.TOOL.avail` | status 0 when the tool is on `PATH`, else 1; prints nothing, starts no process (`command -v`) |
| `ext.TOOL.FUNC [ARGS] [OUTVAR]` | the same function name and arguments in every tool library that can do it |

`avail` only looks the command up; it does not run it.  So `avail` can be true for a tool that does
not work (the macOS `/usr/bin/python3` stub without the Command Line Tools), and a topic library must
treat a failing `FUNC` as "this tool cannot answer".

Every `FUNC` returns status 0 on success, 1 when the tool is missing, fails or prints something that
is not the expected value (OUTVAR is then set empty, and nothing is printed), and 2 for a bad argument or
OUTVAR name.  OUTVAR is optional; without it the value is printed.

**The order of the providers is by measured cost, cheapest first, and only among providers that give the
same answers.**  A provider that disagrees on some input is not added until it is shown to agree (see
`parse`, below).  Where the tools differ for a reason other than cost (a half-closing connector, `-H` of
`ext.tcp.connect`), the reason is written next to the order.

## ext.time

| function | meaning | providers, in order |
|---|---|---|
| `ext.time.now [PRECISION [OUTVAR]]` | time since the epoch; PRECISION is `sec` (the default, also for `""`), `millis` or `micro` | date, perl, python3 |
| `ext.time.now_sec`, `now_millis`, `now_micro [OUTVAR]` | aliases of `ext.time.now sec`, `millis`, `micro` | same |
| `ext.time.format [-u] EPOCH FORMAT [OUTVAR]` | EPOCH (empty: now) formatted with strftime(3); `-u` is UTC | date, perl, python3 |
| `ext.time.epoch YEAR MONTH DAY HOUR MINUTE SECOND [OUTVAR]` | local epoch seconds for those fields; fields are non-negative whole numbers, ranges are the caller's | date, perl, python3 |
| `ext.time.isdst [EPOCH [OUTVAR]]` | 1 when local time at EPOCH (empty: now) is daylight saving time, else 0 | perl, python3 (date has no field) |
| `ext.time.monotonic [OUTVAR]` | microseconds from a monotonic clock, no fixed epoch: compare two readings from the same tool | perl, python3 (POSIX `date` has none) |
| `ext.time.parse [-u] TEXT FORMAT [OUTVAR]` | TEXT parsed with strftime(3) FORMAT, as epoch seconds; local time, or UTC with `-u` | perl only |

`ext.time.try` (`__ext_time_try FUNCTION "TOOL TOOL ..." ARGS...`) is the shared loop: a tool is used when
`ext.TOOL.avail` passes, status 0 ends the search (the later tools are never started), 1 goes on, 2 is returned
at once.  The names are built and called with `eval` (a dotted name cannot be called directly in dash, and an
alias only exists for code read after it is made).  The `eval` costs microseconds against a process of 2 ms or
more.  `ext.time.now` has its own loop, over `now_PRECISION`; the others use `try`.  The wrappers validate
their arguments (status 2, no process) and clear OUTVAR when no tool answered.

`now_sec`, `now_millis` and `now_micro` are not functions: their files set `SHLIBS_ALIAS='__ext_time_now sec'` (and
`millis`, `micro`), so a call goes straight to `ext.time.now` with the precision filled in.

### Measured cost (ms per call, bash 5)

| call | macOS date | macOS perl | macOS python3 | Linux (GNU) date | perl | python3 |
|---|---|---|---|---|---|---|
| now (`date +%s%N`, `time`) | 2.2 | 4.1 | 29.3 | 0.4 | 1.0 | 8.1 |
| format | 2.2 | 12.4 | 28.8 | 0.4 | 6.3 | 8.1 |
| epoch | 2.8 | 8.3 | 27.6 | 0.4 | 4.0 | 8.0 |
| isdst | n/a | 4.2 | 27.5 | n/a | 0.8 | 7.9 |
| monotonic | n/a | 5.3 | 27.5 | n/a | 2.9 | 8.0 |
| parse | 2.3 (BSD, not used) | 11.6 | 30.1 (not used) | | 6.5 | 11.2 |

A failing `date -d` on BSD costs about 2 ms.  Python3 is the slowest everywhere, so it is last.

### Tool libraries and functions

| library | `avail` | notes |
|---|---|---|
| `ext.date` | `command -v date` | `now_sec` `date +%s`; `now_millis`, `now_micro` `date +%s%N` cut to 13 and 16 digits (GNU and macOS both have `%N`; `%3N` and `%6N` are GNU only); `format` `-d @EPOCH` (GNU) then `-r EPOCH` (BSD); `epoch` local only |
| `ext.perl` | `command -v perl` | core `time`; `Time::HiRes` for millis, micro and monotonic; `POSIX::strftime` (format), `Time::Local` (epoch), `Time::Piece` (parse) |
| `ext.python3` | `command -v python3` | `time`, `time.monotonic`, `time.strftime`, `time.mktime` |

## Files

Every file is the portable default (no extension); nothing here needs a per-shell variant.
`lib/ext/TOOL/__init` (`__init__` in `ext/date`) imports the library's modules.  Each wrapper in `lib/ext/time`
imports the `avail` and the function of the tools it uses, by name.

## ext.tcp

Connector programs (`nc`, `ncat`, `socat`) have their own libraries, `ext.nc`, `ext.ncat` and `ext.socat`, and a
topic library, `ext.tcp`, that picks one.  They differ from the time tools in one way: nothing is run.  A
connector is started by the caller, often in the background between two FIFOs (`net.tcp.helper.open`), so
the function returns the command line, as words quoted with `str.quote` for `eval "set -- $CMD"`.  Status 1
therefore means only "the tool is not installed", never "the tool failed".

| function | meaning |
|---|---|
| `ext.nc.avail`, `ext.ncat.avail`, `ext.socat.avail` | status 0 when the tool is on `PATH` (`command -v`, no process) |
| `ext.nc.connect`, `ext.ncat.connect`, `ext.socat.connect [-c SECONDS] HOST PORT [OUTVAR]` | the command that connects to HOST:PORT with that tool, in OUTVAR or printed; aliases of `__ext_tcp_build TOOL` |
| `ext.tcp.avail [-H] [-T TOOL]` | status 0 when any connector (or TOOL) is installed |
| `ext.tcp.connect [-c SECONDS] [-H] [-T TOOL] HOST PORT [OUTVAR]` | the command from the first usable tool |

What each tool gets: `nc HOST PORT` and `ncat HOST PORT`, with `-c` as `-w` in whole seconds rounded up
(`__ext_tcp_wholesecs`); `socat -t 86400 - TCP:HOST:PORT`, where `-t 86400` stops socat closing 0.5 s after its
input ends (a slower reply would be lost with status 0), `-c` is `,connect-timeout=SECONDS` with decimals
kept, and an IPv6 HOST goes in brackets.  Status 2 (no process started) for a bad option, SECONDS, TOOL,
OUTVAR name or argument count.

`-T TOOL` names the tool and no other, and is honoured with `-H` (it is how `net.tcp.tool` passes the
setting).  `-H` is for a caller that keeps the connection open for reading after the program's input ends:
GNU nc resets there and loses a server's last reply, so the order is ncat, socat, nc.  Without `-H` the
order is nc, socat, ncat.

Measured on macOS (a refused connection, 30 runs, ms per process): BSD `nc` 4.3, GNU `nc` 6.3, `socat` 5.8,
`ncat` 18.0 (`true` 0.2, `perl -e 1` 3.8).  So by cost the order is nc, socat, ncat, which is the order
without `-H`.  With `-H` socat is not first although it is faster than ncat.  Cause, found by running the helper against a server that
replies and closes first: with its input still open, socat closes its output only `-t` seconds after the server closed (not at once, as ncat does), so
with `-t 86400` a reader waiting for end of file waited a day, and the sh `net.tcp.open` tests hung.  `-H` therefore gives socat `-t 1`, and
ncat, which ends at once, stays first.  The price of `-t 1` is a reply that comes more than a second after the input ended being lost
(only the closing of a helper ends the input).  Half-close was checked against a server that replies only after it sees end of input: BSD nc, ncat
and socat returned the reply; Homebrew's GNU netcat 0.7.1 (`nc` and `netcat`) did not exit.  The `nc` provider
also finds `netcat` when there is no `nc` (`nc` wins when both exist), so a system with GNU netcat only as `netcat` still has one; the built
command then starts with `netcat`.

Not in lib/ext: `net.tcp.helper.*` and the watchdogs, which run any command and are process management.  The scan
test `test/unit/ext/external_tcp_tools.test.sh` fails when a file outside lib/ext starts `nc`, `ncat`, `socat` or
`netcat` as a command (an empty allow-list).  The tests of the new libraries use stubs on `PATH`, since nothing
is run: `test/unit/ext/{nc,ncat,socat}/{avail,connect}.test.sh` and `test/unit/ext/tcp/`.

## Decisions

- **No setting for the time order**: it is in the code of each wrapper.  The order is measured (section above) and
  changes only with the measurements.  `ext.time.now` puts perl before python3 for that reason (it was python3
  first).
- **Values are checked before they are returned** (`str.isdigit` and the like), so an error message or banner a
  tool prints on stdout is never passed on as a time.
- **`epoch` is local time only.**  perl's `%s` in UTC mode is unreliable (a struct tm round trip), so there is no `-u`.
- **`parse` is perl only.**  BSD `date -j -f` ignores trailing text with a warning and status 0, and python3's
  `strptime` rejects 30 February where perl, date and mktime normalise it, so neither gives the same answer.  perl
  itself tolerates trailing text after whitespace (`'2023-11-14 junk'` with `%Y-%m-%d` is accepted).
- **A bad argument is status 2** (a usage error, like a bad OUTVAR), not 1, so 1 still means "no tool answered".
- **`avail` is not cached**: `command -v` costs microseconds, and a cache would go stale when `PATH` changes (and
  would make the tests that set `PATH` meaningless).

## Gotchas

- macOS `python3` without the Command Line Tools: `avail` is true, the call fails (and may offer to install the
  tools).  Python3 is last, so it is reached only when date and perl cannot answer.
- Before 1900 BSD `date` and python3 fail on macOS (status 1), so `epoch` and `format` fall through to perl.  GNU
  date refuses a time inside a DST gap and also falls through.  The three tools agree on DST gaps and overlaps.
- `date -r N` is BSD (GNU's takes a file), so `-r` is tried only when no file with that name exists.
- date and perl follow `LC_TIME`, python3 did not until `locale.setlocale` is called (`ext.python3.format` calls it).
- `ext/python`, `ext/dd`, `ext/od` and `ext/openssl` are earlier, unfinished directories (empty or stub files) and
  are not part of this design.

## Tests

`test/unit/ext/<tool>/<function>.test.sh` for each tool function and `test/unit/ext/time/<function>.test.sh` for
each wrapper (order, fall-through, status 2 with no process started, OUTVAR cleared, perf), `try.test.sh` for the
loop, `test/unit/ext/{nc,ncat,socat}/` and `test/unit/ext/tcp/` for the connectors, and the two scan tests.  The
tests that need a particular tool missing, failing or answering differently put stub scripts in `$TEST_DIR/bin`
and set `PATH` to that directory, calling the functions directly (the framework's `run` needs `cat`) and
restoring `PATH` before asserting.  The tests of the real tools return early when the tool is not installed.

```sh
test/run.sh ext
test/run.sh -v -s bash ext.time.now
```

The `test_perf` budgets are estimates from the table above (25 ms for a date process, 40 to 60 ms for perl, 250 ms
for python3, 2 ms for the connector builders): lower them to about four times the measured figures when a run
shows them.  Run the heavy tests out of a normal run (`test/run.sh -X shlibs.export -X cmd.wget -X cmd.curl`).

## Known bugs

None known.
