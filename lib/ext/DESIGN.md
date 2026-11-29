# lib/ext: external tools

Libraries that call a program outside the shell (`date`, `perl`, `python3`, `nc`, `ncat`, `socat`, `od`, `hexdump`,
`dd`) and turn its answer into a shlibs result.  One library per tool, named for the tool: `ext.date`, `ext.perl`,
`ext.python3`, `ext.nc`, `ext.ncat`, `ext.socat`, `ext.od`, `ext.hexdump`, `ext.dd`.  A topic library answers one
question by asking whichever tool is installed and gives the same answers: `ext.time` for time, `ext.tcp` for a
connector command, `ext.bytes` for bytes as numbers.  Callers use the topic library, never a tool library.

**The rule:** no file in lib outside lib/ext starts an external command (`date`, `perl`, `python3`, `nc`, `od`, `dd`, `rm`,
`mv`, `mkdir`, `sed`, `tr`, `sleep`, `ps`, `id`, `uname`, `openssl` and the rest of the list in
`test/unit/ext/external_tools.test.sh`).  Builtins (`kill`, `wait`, `read`, `command -v`) are not external.
**Exempt:** `lib/shlibs/{install,getfunc,hasfunc,which,_bundle}` (they run before or beside the loader, so no ext
function is there) and `lib/server.sh` (a standalone test server).

**Layering, for every topic:**

1. Callers use topic functions only, named for the question they answer (`ext.fs.remove`, `ext.bytes.dump`), never
   for a tool.  `test/unit/ext/topic_functions_only.test.sh` fails when a file outside lib/ext calls a tool
   library's function.
2. A tool has its own library `lib/ext/<tool>/` with `__init__`, `avail` (`command -v`) and one file per function,
   named as the topic function (`ext.od.dump`).  A tool function checks nothing beyond the argument count.
3. A topic function checks and normalises its arguments (status 2, no process started) and calls
   `ext.try FUNCTION 'tool tool ...' ARGS`.  Providers are a fallback chain for a machine where the first tool is
   missing, cheapest first; they must give the same answers, so a tool function returns 1 for input outside the
   subset where they agree.
4. `ext.try` (lib/ext/try) is the one loop: a tool is used when `ext.TOOL.avail` passes; 0 ends the search, 1
   ("cannot answer") goes on to the next tool, 2 (bad argument) and 3 (the tool ran and the answer is no or it
   failed) are returned at once.  Status 1 when no tool answered.
5. Every library has `__init__` (the loader sources that name); `test/unit/ext/init.test.sh` checks that it lists
   every function file.

Topics and their tool libraries (a topic function checks its arguments and calls `ext.try`):

| Topic | Tool libraries (cheapest first) |
|---|---|
| `ext.time` | date, perl, python3 |
| `ext.bytes` | od, hexdump, dd, perl, python3 |
| `ext.tcp` | nc, ncat, socat |
| `ext.fs` | the tool, then perl, then python3, for remove, move, copy, mkdir, rmdir, chmod, touch, mkfifo, cat, readlink; `stat`: gnustat, bsdstat, perl, python3; `statall`: gnustat, bsdstat, python3 (needs a birth time); `find`: find |
| `ext.proc` | `sleep`, `sleepbg`: sleep, perl, python3; `exists`: ps, perl, python3; `comm`: procfs, ps; sh (`watchdog`, `supervise`: these EXEC) |
| `ext.sys` | `uname`: uname, perl, python3; `uid`, `username`: id, perl, python3; `getconf`: getconf, python3; `cpus`: getconf, nproc, sysctl, procfs, python3; `dmidecode`: sysfs, dmidecode (kenv too); od/hexdump/perl/python3 (`endian`) |
| `ext.text` | `groups`, `resub`: sed, perl, python3; `match`: awk, perl, python3; `case`: tr, awk (ASCII text only); `tagsplit`: tr, perl, python3; `sort`: sort, perl, python3; `lt`: expr, awk, perl, python3 |
| `ext.tls` | openssl (`exchange`, `exchangebg`, `connect`, `watch`; the `s_client` option logic and the once-per-shell probe are here) |

The perl and python3 regex providers (`groups`, `resub`, `match`) answer only inside the subset on which they agree
with POSIX: `ext.text.ereguard` (a helper) rejects alternation, a quantifier after a group, lazy or possessive
quantifiers, `\d`-style escapes, brackets with backslashes and odd `{`; they also need printable-ASCII, one-line
input, `resub` needs an ERE that cannot match the empty string, and python3 takes no `[:class:]`.  Outside the
subset they return 1 and the next tool answers.  `test/unit/ext/text/agree.test.sh` runs every installed provider
over the same inputs and fails when two differ.  There is no grep provider: `grep -o` is not POSIX and awk is
always present.

Topic statuses: 0 success or yes; 1 the tool ran and said no or failed (OUTVAR cleared); 2 bad argument, no process
started; 3 no tool could answer (OUTVAR cleared).  `ext.try` returns 1 when no tool answered and the topic function
turns that into 3, and a tool's 3 into 1.  The perl and python3 fallbacks of ext.md are built for text, sys, proc and fs.  They only take the cases in which they give the
same answer as the tool: an input outside that subset is status 1, so the next provider answers (perl `move` declines across
file systems, `fscopy` declines `-a` and non-regular sources, `mkdir` and `chmod` take octal modes only, `readlink -f` declines a
path that is not there, python3 `getconf` answers only sysconf names with a value). The agreement tests (`agree.test.sh` in
`test/unit/ext/{text,fs,sys,proc}`) compare every provider with the tool.  Helper files that are not public functions (`ext.openssl`'s `probe`, `args`
and `add`, `ext.bytes`'s `opts` and `copyrun`) are exempt in `test/unit/ext/init.test.sh`.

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

`ext.try` (`__ext_try FUNCTION "TOOL TOOL ..." ARGS...`, lib/ext/try) is the shared loop: a tool is used when
`ext.TOOL.avail` passes, status 0 ends the search (the later tools are never started), 1 goes on, 2 and 3 are returned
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
`lib/ext/TOOL/__init__` imports the library's modules.  Each wrapper in `lib/ext/time`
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

## ext.bytes

Bytes as decimal numbers, for `data.bytes`, `io.fd.readwords`, `io.fd.copy`, `fs.stream.read` and `sys.arch`.  The callers
want an answer, not a tool, so the library is named for the question, like `ext.time`.  The decimal numbers are
`od -An -v -tu1` text: whitespace between them, blanks in front, a few lines; every provider's text is split by
`str.words` the same way.

| function | meaning | callers |
|---|---|---|
| `ext.bytes.dump [-f FILE] [-j OFF] [-N N] [OUTVAR]` | the bytes of FILE (stdin without `-f`) as numbers | `data.bytes.read` (`-f`), `.fromstr` (stdin), `fs.stream.read` (fallback) |
| `ext.bytes.read [-f FILE] [-j OFF] [-N LIMIT] COUNT [OUTVAR]` | **one read(2)** of at most COUNT bytes, from stdin (the caller redirects `<&"$fd"`) or from FILE at OFF; nothing past COUNT is taken from a pipe, FIFO or socket | `io.fd.readwords` (default and zsh), `fs.stream.read` |
| `ext.bytes.copy COUNT GOTVAR` | one read of at most COUNT bytes from stdin written raw to stdout; GOTVAR gets the count | `io.fd.copy` |
| `ext.bytes.random COUNT [OUTVAR]` | COUNT random bytes (`/dev/urandom`) | `data.bytes.random` |

| tool library | `dump` | `read` | `copy` | `random` | `endian` (now `ext.sys.endian`, same providers) | cost (macOS, ms/call) |
|---|---|---|---|---|---|---|
| `ext.od` | yes | no | no | yes | yes | 2.6 |
| `ext.hexdump` | yes | no | no | yes | yes | 2.6 |
| `ext.dd` | no | yes (aligned offset only) | yes | no | no | 3.3 with od, 2.6 copy |
| `ext.perl` | yes | yes | yes | yes | yes | 5.2 |
| `ext.python3` | yes | yes | yes | yes | yes | 40 |

Order is the measured cost, cheapest first: `dump`, `random`, `endian` try od, hexdump, perl, python3; `read` and `copy`
try dd, perl, python3.  The shared loop `ext.try`: a provider that fails or cannot answer (status 1) hands
over to the next, status 2 is returned at once.  `ext.fs.copy` has its own tool function name, `fscopy`
(`ext.cp.fscopy`, `ext.perl.fscopy`, `ext.python3.fscopy`), so `copy` means the one-read byte copier in every
tool library and a tool library never needs two functions with the same name.

**Who may answer is a rule, not a preference.**  `read` and `copy` promise one `read(2)`.  od, hexdump (and `head -c`) read
ahead on a pipe (BSD `od -N 10` took all 100 bytes of a pipe), so they are not providers of `read`; only dd (`bs=COUNT count=1`),
perl (`sysread`) and python3 (`os.read`) keep the promise.  dd skips whole blocks (it seeks on a file in BSD and GNU, where BSD `od -j`
reads and discards: 140 ms to reach 8 MB), so for `-j OFF` it answers only an OFF that is a multiple of COUNT and returns 1 for the rest;
perl and python3 seek to any offset.  `fs.stream.read` calls `ext.bytes.read` first and `ext.bytes.dump -j` (od) when nothing can
answer.

The tool functions are positional and unchecked (`ext.od.dump FILE OFFSET LIMIT [OUTVAR]`, `ext.dd.read FILE OFFSET LIMIT COUNT [OUTVAR]`,
`ext.dd.copy COUNT GOTVAR`, `ext.od.random COUNT [OUTVAR]`, `ext.od.endian [OUTVAR]`, empty words for what is not wanted): the topic
function parses the options once (`__ext_bytes_opts`), checks the numbers, strips leading zeros (od reads `010` as octal) and tests that a
FILE is readable, so a missing file is status 3 from the topic whatever the provider would say.  Status: 0; 1 no provider answered
(OUTVAR cleared); 2 bad argument (no process started); 3 FILE unreadable (`dump` and `read`).  `-N 0` on `dump` and a COUNT of 0 on `random`
are empty without a process.

`copy` finds its count in the last line of the provider's stderr, "N bytes" (BSD, GNU and busybox dd print it; perl and python3 print
the same), with the data going to a duplicate of stdout on descriptor 4 (`__ext_bytes_copyrun`, which restores descriptor 4, so a caller may
have it open).  `dd` reports 0 bytes for a read error as for the end of the data, so `copy` and `read` cannot tell them apart.

Costs: od 3.1, hexdump 3.4, xxd -p 3.0 (hex; the conversion loop makes it lose, so it is not a provider), dd | od 3.6 per 4 KB; perl
`sysread` 5.2 ms, python3 40 ms.  The wrapper adds a function call, an option loop and the provider loop (about 0.2 ms in dash).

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
- `ext/python` is an earlier, unfinished directory (`now_sec`, `now_millis`, unused) and is not part of this design.
- A directory given to `ext.od.dump` is not an error (od exits 0); `ext.bytes.dump` and `.read` check the file first (status 3).

## Tests

`test/unit/ext/<tool>/<function>.test.sh` for each tool function (also `od`, `dd`; `external_tools.test.sh` is the scan) and `test/unit/ext/time/<function>.test.sh` for
each wrapper (order, fall-through, status 2 with no process started, OUTVAR cleared, perf), `test/unit/ext/try.test.sh` for the
loop, `test/unit/ext/{nc,ncat,socat}/` and `test/unit/ext/tcp/` for the connectors, and `external_{time,tcp}_tools.test.sh` plus the generic `external_tools.test.sh` (scans).  The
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
