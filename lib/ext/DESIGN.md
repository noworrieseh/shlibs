<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/ext: external tools and the APIs over them

`lib/ext/tool/` holds the libraries that call a program outside the shell (`date`, `perl`, `python3`, `nc`,
`ncat`, `socat`, `od`, `hexdump`, `dd`, `openssl`, `gnutls-cli`) and turn its answer into a shlibs result: one
library per tool, named for the tool (`ext.tool.date`, `ext.tool.perl`, `ext.tool.nc`, ...).  `lib/ext/` itself holds
only the general-purpose APIs: a topic library answers one question by asking whichever tool is installed and gives
the same answers — `ext.time` for time, `ext.tcp` for a connector command, `ext.bytes` for bytes as numbers, and
`ext.fs`, `ext.proc`, `ext.sys`, `ext.text`, `ext.tls`.  Callers use the topic library, never a tool library.

**A public API in `lib/ext` names the answer, never the tool's flag, keyword or raw argument vector.**  A caller asks
`ext.sys.system_name`, `ext.sys.long_bit`, `ext.sys.system_product_name`, `ext.fs.mtime` or
`ext.fs.paths -t f DIR`; it never writes `ext.sys.uname s`, `ext.sys.getconf LONG_BIT`,
`ext.sys.dmidecode system-product-name`, `ext.fs.stat mtime FILE` or a `find` expression.  Tool libraries expose the
same semantic names (`ext.tool.uname.system_name`, `ext.tool.getconf.long_bit`,
`ext.tool.dmidecode.system_product_name`, `ext.tool.gnustat.mtime`).  Only a file whose name starts with `_` knows that the
question is answered by `uname -s`, `getconf LONG_BIT`, `dmidecode -s system-product-name` or `stat -c %Y`.  Where
many questions share one helper, the public names are rows of that library's `__aliases__` table:

```
# lib/ext/tool/uname/__aliases__
FIELD = system_name machine node_name release
ext.tool.uname.{FIELD} ext.tool.uname._uname __ext_tool_uname_field {FIELD}
```

The loader makes `ext.tool.uname.system_name` an alias for `__ext_tool_uname_field system_name`, so even a caller of a tool
library asks a question and never supplies a flag.  The topic library does the same with its own table
(`lib/ext/sys/__aliases__`, `lib/ext/fs/__aliases__`).

**The rule:** no file in lib outside lib/ext starts an external command (`date`, `perl`, `python3`, `nc`, `od`, `dd`, `rm`,
`mv`, `mkdir`, `sed`, `tr`, `sleep`, `ps`, `id`, `uname`, `openssl` and the rest of the list in
`test/unit/ext/external_tools.test.sh`).  Builtins (`kill`, `wait`, `read`, `command -v`) are not external.
**Exempt:** `lib/shlibs/{install,getfunc,hasfunc,_bundle}` (they run before or beside the loader, so no ext
function is there), and `lib/time/sleep.ksh`, whose `sleep` is ksh93's builtin, not the program.

A helper that only computes a value is not an ext interface: it belongs with the computation (`lib/m` for
arithmetic) and ext calls it when it needs to shape a tool's argument.  For example `ext.tool.nc.connect` and
`ext.tool.ncat.connect` use `m.ceil` to round a fractional connect limit up to `-w` in whole seconds.

**Layering, for every topic:**

1. Callers use topic functions only, named for the question they answer (`ext.fs.remove`, `ext.bytes.dump`), never
   for a tool.  `test/unit/ext/topic_functions_only.test.sh` fails when a file outside lib/ext calls a tool
   library's function.
2. A tool has its own library `lib/ext/tool/<tool>/` with `__init__`, `avail` (`command -v`) and public functions named
   for the question (`ext.tool.od.dump`, `ext.tool.uname.system_name`).  A function whose tool syntax is private lives in a
   `_` file and is exported by an `__aliases__` row.  A tool function checks its arguments and OUTVAR name.
3. A topic function checks and normalises its arguments, validates the configured tool order with `ext.order`
   (status 2, no process started) and calls `ext.try FUNCTION "$TOOLS" ARGS`.  Providers are a fallback chain for
   a machine where the first tool is missing; the default is cheapest first, and they must give the same answers,
   so a tool function returns 1 for input outside the subset where they agree.
4. `ext.try` (lib/ext/try) is the one loop: a tool is used when `ext.tool.TOOL.avail` passes; 0 ends the search, 1
   ("cannot answer") goes on to the next tool, 2 (bad argument) and 3 (the tool ran and the answer is no or it
   failed) are returned at once.  Status 1 when no tool answered.
5. Every library has `__init__` (the loader sources that name); `test/unit/ext/init.test.sh` checks that it lists
   every function file.

### Tool orders are settings

Every list of tools a topic tries is a `setting.define` declaration, not a literal in the function:
`setting.define ext.tls 'openssl gnutls'` makes `SHLIBS_CFG_ext_tls` the TLS client order, and
`setting.define ext.tcp.forward 'socat ncat python3'` makes `SHLIBS_CFG_ext_tcp_forward` the relay
order.  A wrapper reads the variable with a plain expansion and validates it with `ext.order`
(lib/ext/order) before calling `ext.try`; an empty, unknown, repeated or malformed name is status 2
with no process started.  A setting is the whole chain: `SHLIBS_CFG_ext_tls=gnutls` pins
gnutls, while `SHLIBS_CFG_ext_tls='gnutls openssl'` prefers it and keeps openssl as fallback.  A
script can use `setting.set ext.tls gnutls`, or `local SHLIBS_CFG_ext_tls=gnutls` for one function's
calls.  No tool outside the setting is tried, and there is no `-T TOOL` option: the setting is how a
caller chooses a tool.  `ext.order` takes an optional ALLOWED whitelist; the `ext.tcp` wrappers call it
without one, so each name in the setting must be a safe token with an `ext.tool.TOOL.avail` provider that the
wrapper imported.  That is validation only, not a fallback chain.  `setting.lib ext` lists the
declared orders.

Every topic function has a setting of its own; the key is the question (`ext.fs.size`,
`ext.sys.system_product_name`, `ext.text.sort`), and `setting.lib ext` lists every declared key with its
default.  The eight stat questions and the 26 system-information questions each have a setting, not one shared
`stat` or `dmidecode` setting: a script can ask for the size from `python3` while leaving mtime on the cheaper
`stat`.  `ext.tcp.avail` reads the `ext.tcp.connect`/`ext.tcp.forward` settings, and `ext.time.now` is an alias
of `ext.time.now_sec`, sharing that question's setting.

| Topic | Settings (default tool order) |
|---|---|
| `ext.time` | `now_sec` (also `now`), `now_millis`, `now_micro`, `format`, `epoch`, `parse`, `parse_iso`: date perl python3; `isdst`, `monotonic`: perl python3 |
| `ext.bytes` | `dump`, `random`: od hexdump perl python3; `read`, `copy`: dd perl python3 |
| `ext.tcp` | `connect`: nc socat ncat; `connect_h`: ncat socat nc; `forward`: socat ncat python3; `avail` uses `connect` and `forward` |
| `ext.fs` | `remove`: rm perl python3; `move`: mv perl python3; `copy`: cp perl python3; `mkdir`: mkdir perl python3; `rmdir`: rmdir perl python3; `chmod`: chmod perl python3; `touch`: touch perl python3; `settimes`: touch python3 perl (existing files only; `touch` sets whole seconds and declines a fraction, python3 is exact to the nanosecond and does `-h`, perl keeps a fraction to about 0.1 us and declines `-h` and times before 1970); `mkfifo`: mkfifo perl python3; `cat`: cat perl python3; `readlink`: readlink perl python3; `size`, `mtime`, `atime`, `ctime`, `mode`, `uid`, `gid`, `nlink`: gnustat bsdstat perl python3; `file_info`: gnustat bsdstat python3; `paths`: find |
| `ext.proc` | `sleep`, `sleepbg`: sleep perl python3; `exists`: procfs ps perl python3; `comm`, `state`: procfs ps; `children`: ps procfs (both list every process with its parent, `ppids`; the tree is walked in the topic function); `watchdog`, `supervise`: sh (these EXEC) |
| `ext.sys` | `system_name`, `machine`, `node_name`, `release`: uname perl python3; `long_bit`: getconf python3; `uid`, `username`: id perl python3; `cpus`: getconf nproc sysctl procfs python3; `endian`: od hexdump perl python3; each of the 26 DMI questions has its own cheapest-first order from the table below |
| `ext.text` | `groups`, `resub`: sed perl python3; `match`: awk perl python3; `case`: tr awk perl (awk: ASCII text only; perl: UTF-8 locales, for a tr that changes bytes, not characters); `tagsplit`: tr perl python3; `sort`: sort perl python3; `lt`: expr awk perl python3 |
| `ext.tls` | `ext.tls`: openssl gnutls (all of `exchange`, `exchangebg`, `connect`, `watch`, `avail`; each tool's option logic is in its own library, including openssl's once-per-shell probe) |

The DMI questions are the full `dmidecode -s` family, with underscores in the semantic names and the `-s`
keyword confined to `lib/ext/tool/dmidecode/_dmidecode`:

| question | default providers |
|---|---|
| `bios_vendor`, `bios_version` | system_profiler sysfs kenv dmidecode |
| `bios_release_date` | sysfs kenv dmidecode |
| `bios_revision`, `firmware_revision` | system_profiler dmidecode |
| `system_manufacturer`, `system_product_name`, `baseboard_manufacturer`, `chassis_manufacturer` | system_profiler sysfs kenv dmidecode |
| `system_version` | system_profiler sysctl sysfs kenv dmidecode |
| `system_serial_number`, `system_uuid`, `chassis_serial_number` | system_profiler ioreg sysfs kenv dmidecode |
| `system_sku_number` | dmidecode |
| `system_family`, `processor_family`, `processor_manufacturer` | sysctl dmidecode |
| `baseboard_product_name` | ioreg sysctl sysfs kenv dmidecode |
| `baseboard_version`, `baseboard_asset_tag`, `chassis_version`, `chassis_asset_tag` | sysfs kenv dmidecode |
| `baseboard_serial_number` | ioreg system_profiler sysfs kenv dmidecode |
| `chassis_type` | system_profiler sysctl dmidecode |
| `processor_version`, `processor_frequency` | sysctl system_profiler dmidecode |

`ext.tool.sysfs` reads `/sys/class/dmi/id` with the shell; `ext.tool.kenv` reads FreeBSD SMBIOS variables; `ext.tool.dmidecode`
needs root; `ext.tool.sysctl`, `ext.tool.ioreg` and `ext.tool.system_profiler` are the macOS providers from `dmidecode-mac.sh`.
No provider returns a literal `unavailable`: a field that is not on the machine is status 1 or 3 with OUTVAR
cleared.  `sys.vendor` asks `ext.sys.system_manufacturer`, not a keyword.

### ext.tls providers

The default order is `openssl gnutls`, from the setting `ext.tls` (`SHLIBS_CFG_ext_tls`): openssl is first because it
is the more complete client (its own `-proxy`, and `-verify_hostname`/`-verify_ip` on OpenSSL 3), and its messages
are what `net.tls` parses.  Setting `ext.tls=gnutls` uses only gnutls; `ext.tls='gnutls openssl'` prefers it but
keeps openssl as fallback.  gnutls answers when openssl is missing or declines in the default order.
`ext.tool.gnutls` maps the same topic options onto `gnutls-cli`: `-k` is `--insecure`, `-C` is `--x509cafile`,
and gnutls-cli checks the host name itself, so `-s SESSFILE` is only removed (no file is written and the
caller's session-based name check is skipped).  gnutls-cli has no proxy option: for `-x` the shared client
script asks `ext.tcp.forward` for a local relay and connects to that port with `--sni-hostname`/
`--verify-hostname` of the real HOST; when no forwarder is installed, or for a proxy that is not HOST:PORT,
the tool returns 1 and openssl is asked instead.  The caller's `ext.tcp.forward` order is passed to that
script as an internal argument (a shell setting is not inherited by a child), and the script assigns it
before importing `ext.tcp.forward`.  The script points `--logfile` at a FIFO and streams it to
stderr (ERRFILE for `exchange`/`exchangebg`, the inherited stderr of PREFIX.err for a kept connection), so
the messages arrive live without a second copy at the end.  Both `watch` tools accept both clients' signs of a
handshake: `ext.tls.watch` has no way to know which tool opened the connection; an optional DATAFILE that is
not empty (net.tls.ext -c passes its response file) counts as a handshake too.  Statuses are the tool statuses
of ext.try.

**ext.proc and lib/proc.** ext.proc answers what needs a tool: whether a process exists, its name, its state
(`ext.proc.state`: one letter; Z is a zombie, which `kill -0` still finds), its children (`ext.proc.children
[-r]`), and runs the exec'ing helpers.  lib/proc is the layer above (lib/proc/DESIGN.md): it starts, waits for and
stops a script's own processes with the shell's builtins and calls these only for those questions.  Nothing here
imports proc.  The tool order follows the cost: procfs first where a question is one file (`exists`, `comm`,
`state`: the shell reads /proc itself, no process), ps first for `children`, which needs every process (one ps,
against one file per process for procfs; procfs is there for a system without ps).  Measured 2026-12-09 on macOS with about 650 processes: the ps listing 11 ms, the walk for -r about 8 ms in
bash (two passes; a third pass is needed only for a child listed before its parent).  perl and python3 add nothing
for `state` or `children` on macOS without calling ps or sysctl themselves, so they are not providers.  `ps -o stat=`
is not in POSIX's field list but macOS, the BSDs and procps have it, and macOS shows Z for a zombie (checked
2026-12-09); `ps -A -o pid= -o ppid=` uses POSIX fields only.  `ext.proc.watchdog -s SIGNAL ... PID...` signals
several processes with any signal (TERM by default, as before): proc.stop's grace is `-s KILL`.  `-p` adds the
watchdog's parent, the shell that started it (a subshell's own id, which `$$` is not and dash and bash 3.2 cannot
tell), and `-r INTERVAL` sends the signal again every INTERVAL until the watchdog is stopped: proc.wait -t's timer is
`-s USR2 -r 0.1 -p`.  `-l` makes the flag one line written to FLAGFILE, a FIFO held open (a latch), which wakes a
reader blocked on it: the relays' time limit (`ext.tool.sh.listen`).  The repeats' short sleeps are not recorded in
FLAGFILE.sleep; one left by a stop ends by itself.

**The exec'ing process tools and their pid files** (`ext.proc.supervise`, `ext.proc.watchdog`, `ext.tls.watch`).
For ksh93, the public alias directly `exec`s `/bin/sh -c` so `$!` identifies the watchdog. On 93u+m it passes `.sh.pid` to the dispatcher, which walks to the trap-owning shell for `-p`; older 93u+ uses the dispatcher's `PPID`. The dispatcher validates the setting and arguments before starting a provider. Its timer records the sleep process's own PID and watches the ksh wrapper, so stopping the wrapper ends the timer before it can write the flag. The absolute `/bin/sh` path works when the caller has changed `PATH`. Because the alias replaces its calling shell, use the documented subshell form for calls that may return an error.
A pid file is written by the process it names, before that process does what makes the reader look:
- the supervisor's COMMAND is a small `dash` (`shlibs-ext-supervise-cmd`) that writes its own `$$` to
  PREFIX.child, then opens the FIFOs and execs COMMAND, so the caller's FIFO opens (net.tcp.helper.open)
  return only after PREFIX.child is complete.  PREFIX.status is written to PREFIX.status.t and renamed.
  Before, the supervisor wrote PREFIX.child after the fork, in no order with the opens: under load
  `net.tcp.helper.open -c` read it missing or empty and called a live connection refused, and
  `net.tcp.helper.close` fell back to SIGKILL for the supervisor, leaving COMMAND on the FIFOs of a slot
  that net.http.requests then reused.
- the supervisor does not exit before the caller's FIFO opens have returned, when PREFIX.ack is a FIFO:
  PREFIX.ack is a latch (lib/proc/DESIGN.md, "Latches"), held by hand since the supervisor is a separate sh.  It
  holds PREFIX.ack open with `<>` from before it starts COMMAND, and after the status it reads one line
  from it, which the caller writes (`proc.latch.release PREFIX.ack`, never waiting) once both its opens are
  done.  It is a handshake, not a delay.  The supervisor is the caller's child, and when COMMAND failed at
  once (a refused connection) its exit (SIGCHLD) could come while the caller was still in its open of
  PREFIX.out: bash 5 restarts that open, which then waits for good for a writer that is gone.  The watcher
  writes the line itself when SCRIPTPID is gone, and TERM ends the read, so a caller that cannot answer
  does not hold it.  Without PREFIX.ack (a caller that does not open the FIFOs) nothing changes.
- a watchdog's sleep is a small `dash` (`shlibs-ext-watchdog-sleep`) that writes its own `$$` to FLAGFILE.sleep,
  checks that the watchdog is still alive, and only then execs `sleep`.  The watchdog's id is passed to it as an
  argument (the watchdog's `$$`), not read from the sleep's `$PPID`: a shell takes `$PPID` when it starts, so one
  that started after its watchdog was killed read 1 (always alive) and ran its whole time.  proc.watchdog.stop
  kills the watchdog, waits for it, then reads FLAGFILE.sleep: either the id was there to kill, or the
  sleep finds its watchdog gone and ends.  Before, the watchdog wrote the id after forking, and a stop in
  between left the sleep running for the whole time limit.
Each costs one more `sh` (about 2 ms with macOS's /bin/sh) per connection or watchdog.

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
path that is not there, python3 `long_bit` answers only a sysconf LONG_BIT value). The agreement tests (`agree.test.sh` in
`test/unit/ext/{text,fs,sys,proc,time,bytes}`) compare every provider with the tool: clock readings must fall between
two of the first tool's, random bytes must have the same form.  ext.tcp and ext.tls are not compared (their providers
build commands and connections, not answers).  Helper files that are not public functions (`ext.tool.openssl`'s `probe`, `args`
and `add`, `ext.tool.gnutls`'s `args` and `add`, `ext.bytes`'s `opts` and `copyrun`, and the `_uname`, `_getconf`, `_stat`,
`_dmi`, `_dmidecode`, `_kenv` and `_find` files behind alias tables) are exempt in `test/unit/ext/init.test.sh`.

Prefer lib/time where the shell has its own clock: every `ext` call starts a process (about 2 ms for `date`,
4 ms for `perl`, 28 ms for `python3`, measured on macOS).

## Tool libraries

The libraries that run the programs themselves live in `lib/ext/tool/` and are named
`ext.tool.TOOL` (`ext.tool.date`, `ext.tool.perl`, ...); `lib/ext/tool/DESIGN.md` describes their
convention and lists them.  The topics in `lib/ext/` call them, never the other way round.  A tool order
is by measured cost, cheapest first, among providers that agree on the answer; it is a setting, so a
caller can change it without editing a library.  Where tools differ for a reason other than cost (a
half-closing connector, `-H` of `ext.tcp.connect`), the reason is written next to the order.

## ext.time

| function | meaning | providers, in order |
|---|---|---|
| `ext.time.now [OUTVAR]` | an alias of `ext.time.now_sec`: seconds since the epoch | date, perl, python3 |
| `ext.time.now_sec`, `now_millis`, `now_micro [OUTVAR]` | seconds, milliseconds or microseconds since the epoch; one setting each | date, perl, python3 |
| `ext.time.format [-u] EPOCH FORMAT [OUTVAR]` | EPOCH (empty: now) formatted with strftime(3); `-u` is UTC | date, perl, python3 |
| `ext.time.epoch YEAR MONTH DAY HOUR MINUTE SECOND [OUTVAR]` | local epoch seconds for those fields; fields are non-negative whole numbers, ranges are the caller's | date, perl, python3 |
| `ext.time.isdst [EPOCH [OUTVAR]]` | 1 when local time at EPOCH (empty: now) is daylight saving time, else 0 | perl, python3 (date has no field) |
| `ext.time.monotonic [OUTVAR]` | microseconds from a monotonic clock, no fixed epoch: on Unix both tools read CLOCK_MONOTONIC; where python3 falls back to `monotonic_ns()`, compare two readings from the same tool | perl, python3 (POSIX `date` has none) |
| `ext.time.parse [-u] TEXT FORMAT [OUTVAR]` | TEXT parsed with the shlibs-owned `%Y %m %d %H %M %S` subset, as epoch seconds; local time, or UTC with `-u` | date, perl, python3 |
| `ext.time.parse_iso TEXT [OUTVAR]` | TEXT parsed with the shlibs-owned ISO profile (`YYYY-MM-DD`, optional time and zone), as epoch seconds; no zone means UTC | date, perl, python3 |

`ext.try` (`__ext_try FUNCTION "$TOOLS" ARGS...`, lib/ext/try) is the shared loop behind every question,
including the `now_sec`, `now_millis` and `now_micro` questions: a tool is used when `ext.tool.TOOL.avail` passes,
status 0 ends the search (the later tools are never started), 1 goes on, 2 and 3 are returned at once.  The
names are built and called with `eval` (a dotted name cannot be called directly in dash, and an alias only
exists for code read after it is made).  The `eval` costs microseconds against a process of 2 ms or more.  The
wrappers validate their arguments and the setting (status 2, no process) and clear OUTVAR when no tool answered.

`ext.time.parse` and `ext.time.parse_iso` define their syntax in shlibs, not in a tool.  The shell
accepts only `%Y`, `%m`, `%d`, `%H`, `%M`, `%S`, `%%` and literals (fixed two- or four-digit widths) or
the documented ISO profile, checks the date and time, and passes plain numeric fields to
`ext.tool.TOOL.parse Y M D H MI S UTC [OUTVAR]`.  Each provider hides its own flags: `date -d`/`-j -f`,
`Time::Local::timelocal`/`timegm`, or `time.mktime`/`calendar.timegm`.  That is what lets all three tools
answer the same question; perl's old `Time::Piece` format dialect, GNU date's free-form `-d`, BSD
date's `-j -f` field defaults and python3's `strptime` strictness are not public APIs.  An explicit ISO
zone is applied in the shell after the tool reads the fields as UTC.  Unsupported syntax is status 2;
text that does not match is status 1; neither starts a process.

`ext.time.now` is not a function: its file imports `ext.time.now_sec` and sets `SHLIBS_ALIAS=__ext_time_now_sec`,
so the two names ask exactly the same question, use the same `ext.time.now_sec` setting and cost one function
call.  There is no precision argument to dispatch on.

### Measured cost (ms per call, bash 5)

| call | macOS date | macOS perl | macOS python3 | Linux (GNU) date | perl | python3 |
|---|---|---|---|---|---|---|
| now (`date +%s%N`, `time`) | 2.2 | 4.1 | 29.3 | 0.4 | 1.0 | 8.1 |
| format | 2.2 | 12.4 | 28.8 | 0.4 | 6.3 | 8.1 |
| epoch | 2.8 | 8.3 | 27.6 | 0.4 | 4.0 | 8.0 |
| isdst | n/a | 4.2 | 27.5 | n/a | 0.8 | 7.9 |
| monotonic | n/a | 5.3 | 27.5 | n/a | 2.9 | 8.0 |
| parse from validated fields | 2.8 | 8.3 | 27.6 | 0.4 | 4.0 | 8.0 |

A failing `date -d` on BSD costs about 2 ms.  Python3 is the slowest everywhere, so it is last.

### Tool libraries and functions

| library | `avail` | notes |
|---|---|---|
| `ext.tool.date` | `command -v date` | `now_sec` `date +%s`; `now_millis`, `now_micro` `date +%s%N` cut to 13 and 16 digits (GNU and macOS both have `%N`; `%3N` and `%6N` are GNU only); `format` `-d @EPOCH` (GNU) then `-r EPOCH` (BSD); `epoch` local only; `parse` `-d` (GNU) then `-j -f` (BSD), with `-u` for UTC |
| `ext.tool.perl` | `command -v perl` | core `time`; `Time::HiRes` for millis, micro and monotonic; `POSIX::strftime` (format), `Time::Local` (`timelocal`, `timegm` for epoch and parse) |
| `ext.tool.python3` | `command -v python3` | `time`, `time.clock_gettime_ns(CLOCK_MONOTONIC)` with `time.monotonic_ns()` where that is absent, `time.strftime`, `time.mktime`, `calendar.timegm` |

## Files

Every file is the portable default (no extension); nothing here needs a per-shell variant.
`lib/ext/tool/TOOL/__init__` imports the library's modules.  Each wrapper in `lib/ext/time`
imports the `avail` and the function of the tools it uses, by name.  `lib/ext/time/_iso` is an internal
helper (not a public function) holding the shell-side validation and field contract for `parse` and
`parse_iso`.

## ext.tcp

Connector programs (`nc`, `ncat`, `socat`) have their own libraries, `ext.tool.nc`, `ext.tool.ncat` and `ext.tool.socat`, and a
topic library, `ext.tcp`, that picks one.  They differ from the time tools in one way: nothing is run.  A
connector is started by the caller, often in the background between two FIFOs (`net.tcp.helper.open`), so
the function returns the command line, as words quoted with `str.quote` for `eval "set -- $CMD"`.  Status 1
therefore means only "the tool is not installed", never "the tool failed".

| function | meaning |
|---|---|
| `ext.tool.nc.avail`, `ext.tool.ncat.avail`, `ext.tool.socat.avail` | status 0 when the tool is on `PATH` (`command -v`, no process) |
| `ext.tool.nc.connect`, `ext.tool.ncat.connect`, `ext.tool.socat.connect [-c SECONDS] [-H] HOST PORT [OUTVAR]` | the command that connects to HOST:PORT with that tool, in OUTVAR or printed; each tool builds its own command |
| `ext.tcp.avail [-F] [-H]` | status 0 when a connector (or, with `-F`, a forwarder) in the configured order is installed |
| `ext.tcp.connect [-c SECONDS] [-H] HOST PORT [OUTVAR]` | the command from the first usable tool in `ext.tcp.connect` or, with `-H`, `ext.tcp.connect_h` |
| `ext.tcp.forward [-x PROXY] HOST PORT PIDVAR PORTVAR` | start a local relay from the first usable tool in `ext.tcp.forward` and return its pid and port |
| `ext.tool.socat.forward`, `ext.tool.ncat.forward`, `ext.tool.python3.forward HOST PORT PROXYHOST PROXYPORT PIDVAR PORTVAR` | the tool implementations of that one call |

**How a relay's port is read** (`ext.tool.sh.listen`, 2026-12-09).  Each forwarder starts its relay through
`ext.tool.sh.listen PREFIX err|out SECONDS PIDVAR PORTVAR CMD...`.  The relay's stderr (socat, ncat) or stdout
(python3) goes to a FIFO read by a small sh, which writes the port as one line to a second FIFO, a latch the
caller holds (the protocol of lib/proc's latches, written out by hand: ext does not import proc), then reads on to
the end, so a relay that goes on logging (socat -d -d, one line per connection) never blocks on a full pipe.  The
caller blocks on the latch: the port comes the moment the relay says it, an empty line when the relay ends without
saying it, and `ext.proc.watchdog -l` writes the empty line itself (and TERMs the relay) after SECONDS (10) for a
relay that does neither.  Before, each forwarder looked at a log file every 10 ms, 200 times, and a relay that took
over 2 s to report, on a loaded machine, failed.  The relay is started as `( io.fd.closefrom 3; exec CMD )`: it
holds none of the caller's descriptors above 2 (it held them all before), and `$!` is still its pid.

Each tool's `connect` file owns its option parsing and command shape.  `ext.tcp.connect` only checks the
topic's arguments and setting, adds `-H`/`-c` to the call and asks `ext.try` for the first tool that can
build the command.

What each tool gets: `nc HOST PORT` and `ncat HOST PORT`, with `-c` as `-w` in whole seconds rounded up
with `m.ceil`; `socat -t 86400 - TCP:HOST:PORT`, where `-t 86400` stops socat closing 0.5 s after its
input ends (a slower reply would be lost with status 0), `-c` is `,connect-timeout=SECONDS` with decimals
kept, and an IPv6 HOST goes in brackets.  Status 2 (no process started) for a bad option (including `-T`), SECONDS,
OUTVAR name, setting or argument count.

`ext.tcp.connect` uses exactly `ext.tcp.connect` (`SHLIBS_CFG_ext_tcp_connect`, default
`nc socat ncat`) or, with `-H`, `ext.tcp.connect_h` (`SHLIBS_CFG_ext_tcp_connect_h`, default
`ncat socat nc`); `ext.tcp.avail` uses the former for connectors.  There is no `-T` option: a caller
that needs one tool sets the order, as `net.tcp.tool` does with a local setting for the call.  `-H`
is for a caller that keeps the connection open for reading after the program's input ends: GNU nc
resets there and loses a server's last reply, so the default order is ncat, socat, nc.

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

### ext.tcp.forward

`ext.tcp.forward [-x PROXY] HOST PORT PIDVAR PORTVAR` is the other kind of TCP tool call: it
**starts** a `127.0.0.1` listener on a free port and relays to `HOST:PORT`, through an HTTP `CONNECT` proxy
when `-x PROXY` (`HOST:PORT`, IPv6 host in `[]`) is given.  It returns the process id and the chosen port;
the caller owns the process and stops it with `kill "$PIDVAR"`.  `ext.tool.gnutls` uses it for `-x`, since
`gnutls-cli` has no proxy option, and so does the shell TLS engine of `net.http.requests` for an https
proxy, since lib/net/tls has no CONNECT.  The order is exactly the setting `ext.tcp.forward`
(`SHLIBS_CFG_ext_tcp_forward`, default `socat ncat python3`); `ext.tcp.avail -F` checks the same order.
Status 0 means it is listening, 2 is a bad option (including `-T`), argument or setting (no process),
1 is a tool that ran and failed, and 3 is no tool that can do it.

The providers in the default order are:

| tool | how |
|---|---|
| `socat` | one process: `TCP-LISTEN:0,bind=127.0.0.1,reuseaddr,fork` to `TCP:HOST:PORT` or `PROXY:PROXYHOST:HOST:PORT,proxyport=PROXYPORT`; the chosen port is read from `-d -d` output |
| `ncat` | a chosen high port with `ncat -v --listen 127.0.0.1 PORT --sh-exec 'ncat ...'`; `--proxy PROXYHOST:PROXYPORT --proxy-type http` answers `-x`, and `-v` confirms the port.  ncat cannot report an ephemeral port, so a taken port is retried up to ten times |
| `python3` | a `-I -c` relay that binds `127.0.0.1:0`, prints the port, and accepts connections, doing `CONNECT` itself; a temporary file carries the port without a pipeline, so `$!` is the relay's pid |

Starting a stub forwarder (one process plus one 10-ms wait for its port) measured 20-22 ms per call in all four
shells (`test_perf`, best of 3 over 30 calls); the 100-ms budget is about four times that.  This is not a hot
path: it runs once per proxied connection, not per byte.

Plain `nc` is not a provider: BSD nc can listen on port 0 and can proxy-connect, but not in one command, and
neither mode tells the caller the chosen port.  GNU nc has a local tunnel but no HTTP proxy.  `stunnel` is
not a provider either: it terminates the TLS connection itself and needs a configuration file, so it cannot
hand raw bytes to `gnutls-cli`.  Each provider accepts only the same contract: a local TCP address that the
caller can hand to any client.  A tool that cannot run that contract returns 1 and the next tool is asked.

Not in lib/ext: `net.tcp.helper.*`, the watchdogs and lib/proc, which run any command and are process management.  The scan
test `test/unit/ext/external_tcp_tools.test.sh` fails when a file outside lib/ext starts `nc`, `ncat`, `socat` or
`netcat` as a command (an empty allow-list).  The tests of the new libraries use stubs on `PATH`, since nothing
is run: `test/unit/ext/tool/{nc,ncat,socat}/{avail,connect,forward}.test.sh` (where a forwarder exists),
`test/unit/ext/tool/python3/forward.test.sh` and `test/unit/ext/tcp/`.

## ext.fs

File facts are questions, each with a setting: `ext.fs.size FILE [OUTVAR]`, `mtime`, `atime`, `ctime`, `mode`,
`uid`, `gid` and `nlink`.  A symlink is described itself.  Times are epoch seconds; `mode` is the octal permission
bits without leading zeros (the setuid digit is kept).  The defaults try `gnustat bsdstat perl python3`: the GNU and
BSD stat flavours and the two interpreters answer the same questions, and only an internal `_stat` file knows
`%s`, `%Y`, `%z`, `st_size` or the `lstat` indexes.  `ext.fs.file_info [-L] FILE [OUTVAR]` gives the whole record
in twenty words (`type perm size atime mtime ctime btime uid gid user group nlink ino dev blksize blocks atime_ns
mtime_ns ctime_ns btime_ns`), the answer of one stat process: the times are seconds rounded down and the last four
words are the nanoseconds within them (0 to 999999999; a time before 1970 has a negative second and a positive
nanosecond part).  GNU stat prints such a time as a decimal (`%.9X` gives -86400.5 for second -86401 and 500000000
nanoseconds), so `ext.tool.gnustat.file_info` rebuilds it; BSD stat (`%Fa`) and python3 already give seconds rounded
down.  python3 knows the birth time as a float before Python 3.12, so its `btime_ns` is exact only to about 0.1 us.
The first sixteen words are the older shape of the record.  `ext.fs.settimes [-h] ATIME MTIME FILE...` is the
matching write: epoch seconds with a fraction, `now`, or `-` to leave a time alone, on files that exist; `ext.fs.paths [-t f|d|l] [-n GLOB] [-0] DIR` lists the paths below DIR.  No caller
writes a stat field format or a `find` expression.  The providers call the file's uid `owner_id`: `ext.tool.perl.uid`
and `ext.tool.python3.uid` already answer the different question of the effective user id, so `ext.fs.uid` maps to
`owner_id` before calling `ext.try`.  `fs.file.statfield` and `fs.file.find` call these, and `cmd.stat` formats
`file_info` for its own stat syntaxes.  A bad field name, option or setting is status 2 with no process.

## ext.sys

The uname questions are `ext.sys.system_name`, `machine`, `node_name` and `release`, each with its own
`uname perl python3` setting; `ext.sys.long_bit` asks `getconf python3`.  The 26 system-information questions in
the table above cover the whole `dmidecode -s` family: BIOS, system, baseboard, chassis and processor.  They
replace the old `ext.sys.uname s`, `ext.sys.getconf LONG_BIT`, `ext.sys.dmidecode system-product-name` and
`ext.sys.kenv smbios.system.maker` calls.  `lib/ext/sys/_uname` and `lib/ext/sys/_dmi` own the question-to-setting
dispatch, and each provider library owns the flag, keyword, sysctl key, ioreg property or system_profiler label.
`sys.hostname` asks `ext.sys.node_name`, `sys.arch.info` asks `machine`, `long_bit` and `system_name`, and
`sys.vendor` asks `system_manufacturer`.  No provider returns `unavailable`: that is no answer (status 1 or 3,
OUTVAR cleared).  No caching is done here; callers that cache keep their own cache.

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
| `ext.tool.od` | yes | no | no | yes | yes | 2.6 |
| `ext.tool.hexdump` | yes | no | no | yes | yes | 2.6 |
| `ext.tool.dd` | no | yes (aligned offset only) | yes | no | no | 3.3 with od, 2.6 copy |
| `ext.tool.perl` | yes | yes | yes | yes | yes | 5.2 |
| `ext.tool.python3` | yes | yes | yes | yes | yes | 40 |

The defaults are the measured cost, cheapest first: `dump`, `random`, `endian` try od, hexdump, perl,
python3; `read` and `copy` try dd, perl, python3.  Each order is a setting (`ext.bytes.dump`, etc.).  The shared
loop `ext.try`: a provider that fails or cannot answer (status 1) hands over to the next, status 2 is returned
at once.  A bad setting is status 2 before any process starts.  `ext.fs.copy` has its own tool function name, `fscopy`
(`ext.tool.cp.fscopy`, `ext.tool.perl.fscopy`, `ext.tool.python3.fscopy`), so `copy` means the one-read byte copier in every
tool library and a tool library never needs two functions with the same name.

**Who may answer is a rule, not a preference.**  `read` and `copy` promise one `read(2)`.  od, hexdump (and `head -c`) read
ahead on a pipe (BSD `od -N 10` took all 100 bytes of a pipe), so they are not providers of `read`; only dd (`bs=COUNT count=1`),
perl (`sysread`) and python3 (`os.read`) keep the promise.  dd skips whole blocks (it seeks on a file in BSD and GNU, where BSD `od -j`
reads and discards: 140 ms to reach 8 MB), so for `-j OFF` it answers only an OFF that is a multiple of COUNT and returns 1 for the rest;
perl and python3 seek to any offset.  `fs.stream.read` calls `ext.bytes.read` first and `ext.bytes.dump -j` (od) when nothing can
answer.

The tool functions are positional and unchecked (`ext.tool.od.dump FILE OFFSET LIMIT [OUTVAR]`, `ext.tool.dd.read FILE OFFSET LIMIT COUNT [OUTVAR]`,
`ext.tool.dd.copy COUNT GOTVAR`, `ext.tool.od.random COUNT [OUTVAR]`, `ext.tool.od.endian [OUTVAR]`, empty words for what is not wanted): the topic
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

- **Every tool order is a setting.**  Its default is the measured order in the section above and changes with
  the measurements; a caller can still pin or reorder tools.  The `now_sec`, `now_millis` and `now_micro`
  settings put perl before python3 by default for that reason (it was python3 first).
- **Values are checked before they are returned** (`is.digit` and the like), so an error message or banner a
  tool prints on stdout is never passed on as a time.
- **`epoch` is local time only.**  perl's `%s` in UTC mode is unreliable (a struct tm round trip), so there is no `-u`.
- **`parse` owns its syntax.**  Passing a caller's `FORMAT` straight to a tool was a perl API, not a
  general one: GNU date has no format-driven parse, BSD `date -j -f` fills omitted fields from now and
  ignores trailing text, and python3's `strptime` is a third dialect.  Now the shell accepts only the
  subset in the table above, rejects invalid dates and trailing text before starting a process, and
  lets each provider convert the same numeric fields.  Keep new specifiers out of the public API until
  every provider has an agreement test for them.
- **A bad argument is status 2** (a usage error, like a bad OUTVAR), not 1, so 1 still means "no tool answered".
- **`avail` is not cached**: `command -v` costs microseconds, and a cache would go stale when `PATH` changes (and
  would make the tests that set `PATH` meaningless).

## Gotchas

- macOS `python3` without the Command Line Tools: `avail` is true, the call fails (and may offer to install the
  tools).  Python3 is last, so it is reached only when date and perl cannot answer.
- Before 1900 BSD `date` and python3 fail on macOS (status 1), so `epoch` and `format` fall through to perl.  GNU
  date refuses a time inside a DST gap and also falls through.  The three tools agree on DST gaps and overlaps.
- `date -r N` is BSD (GNU's takes a file), so `-r` is tried only when no file with that name exists.
- date and perl follow `LC_TIME`, python3 did not until `locale.setlocale` is called (`ext.tool.python3.format` calls it).
- `ext.tool.python` is an earlier, unfinished directory (`now_sec`, `now_millis`, unused) and is not part of this design.
- A directory given to `ext.tool.od.dump` is not an error (od exits 0); `ext.bytes.dump` and `.read` check the file first (status 3).
- `sleep` is a builtin in ksh93, so `ext.tool.sleep` would not start a process there, and `sleepbg`'s `$!` would be
  a ksh subshell's.  The `.ksh` files (`avail`, `fraction`, `sleep`, `sleepbg`) find the program with `whence -p sleep`
  and run it by its path, so the pid `sleepbg` gives is the sleep's own, as a watchdog that kills it expects.
- **Fractions of a second.** POSIX `sleep` has to take whole seconds only; macOS, the BSDs, GNU and BusyBox take
  decimals.  `ext.tool.sleep.fraction` asks the program once per shell (`sleep 0.001`), and `ext.tool.sleep.operand`
  turns SECONDS into what it takes: a zero fraction dropped without asking (`3.000` is `3`), any other unchanged or
  rounded up.  `ext.tool.sleep.sleep` and `.sleepbg` answer 1 for a fraction their program does not take, so ext.try
  asks perl and python3 (a refused `sleep 0.25 &` would have ended at once: a time limit of none).  When no tool takes
  it, `ext.proc.sleep` and `.sleepbg` round up and try again.  The sh that a watchdog execs (`ext.tool.sh.watchdog`,
  `ext.tool.openssl.watch`, `ext.tool.gnutls.watch`) has only the program, so it waits the rounded time.  Rounding is
  always up, so a wait or a limit runs long, never short.  The answer is kept in a variable, so a watchdog started
  in a subshell before the shell has asked asks again there (one `sleep 0.001` in the background).

## Tests

`test/unit/ext/tool/<tool>/<function>.test.sh` for each tool function (also `od`, `dd`, `gnutls`; `external_tools.test.sh` is the scan) and `test/unit/ext/<topic>/<function>.test.sh` for
each wrapper (order, fall-through, status 2 with no process started, OUTVAR cleared, perf).  `test/unit/ext/tool_settings.test.sh` lists every declared order and checks that a bad value is status 2 for every wrapper; `test/unit/ext/order.test.sh` tests the validator and `test/unit/ext/try.test.sh` the
loop.  `test/unit/ext/tool/{nc,ncat,socat}/` and `test/unit/ext/tcp/` cover the connectors and forwarders, and `external_{time,tcp}_tools.test.sh` plus the generic `external_tools.test.sh` are scans.  The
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
