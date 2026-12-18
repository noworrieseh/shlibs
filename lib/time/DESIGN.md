<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/time: date and time

Epoch values are integer seconds since 1970-01-01T00:00:00Z.  A negative epoch is valid.  The
functions that take an `EPOCH` print or store the result in an optional final `OUTVAR`.

| function | meaning |
|---|---|
| `time.now [OUTVAR]` | microseconds since the epoch; status 1 when the clock only has whole seconds |
| `time.seconds [OUTVAR]` | whole seconds since the epoch, from `time.now` |
| `time.now_ms [OUTVAR]` | milliseconds since the epoch, from `time.now` |
| `time.now_ns [OUTVAR]` | nanoseconds since the epoch, from `time.now` (last three digits are zero) |
| `time.monotonic [OUTVAR]` | monotonic microseconds, for comparing two readings only |
| `time.sleep SECONDS` | sleep, accepting a decimal fraction; 0 does not wait |
| `time.date FORMAT [OUTVAR]` | the current local time, formatted with strftime(3) |
| `time.stamp FORMAT [OUTVAR]` | the current local time, strftime(3) plus `%f` (microseconds) and `%1f`-`%9f`; no process in bash 4.2+ and zsh, one `ext.time.format` process where there is no other clock (the fraction comes from its `%N`; zeros when the tool has none) |
| `time.format EPOCH FORMAT [OUTVAR]` | EPOCH formatted with strftime(3), local time |
| `time.formatutc EPOCH FORMAT [OUTVAR]` | the same in UTC |
| `time.parse STRING FORMAT [OUTVAR]` | parse STRING with the shlibs-owned `%Y %m %d %H %M %S` subset in local time |
| `time.parseutc STRING FORMAT [OUTVAR]` | the same, interpreting the fields as UTC |
| `time.iso8601 EPOCH [OUTVAR]` | `YYYY-MM-DDTHH:MM:SSZ`, UTC |
| `time.parseiso STRING [OUTVAR]` | parse an ISO 8601 date/time; UTC when there is no zone |
| `time.tzoffset EPOCH [OUTVAR]` | local UTC offset in seconds east of UTC |
| `time.tzname [EPOCH] [OUTVAR]` | local timezone abbreviation at EPOCH, or now |
| `time.isdst [EPOCH] [OUTVAR]` | 1 during daylight saving time, else 0 |
| `time.parts EPOCH ARRAY` | local calendar parts, see below |
| `time.partsutc EPOCH ARRAY` | the same parts in UTC |
| `time.epoch YEAR MONTH DAY [HOUR [MINUTE [SECOND [OUTVAR]]]]` | local epoch for those fields |
| `time.epochutc YEAR MONTH DAY [HOUR [MINUTE [SECOND [OUTVAR]]]]` | the same fields as UTC |
| `time.isleap YEAR` | status 0 when YEAR is a leap year, 1 otherwise |
| `time.days_in_month YEAR MONTH [OUTVAR]` | the month length |
| `time.add EPOCH DELTA [OUTVAR]` | EPOCH plus DELTA seconds |
| `time.diff LATER EARLIER [OUTVAR]` | LATER minus EARLIER in seconds |
| `time.add_days EPOCH DAYS [OUTVAR]` | move by local calendar days, keeping the wall clock |
| `time.add_months EPOCH MONTHS [OUTVAR]` | move by local calendar months, clamping the day |
| `time.add_years EPOCH YEARS [OUTVAR]` | move by local calendar years, clamping 29 February |
| `time.weekday EPOCH [OUTVAR]` | local weekday, 0 is Sunday and 6 is Saturday |
| `time.dayofyear EPOCH [OUTVAR]` | local day of year, 1 to 366 |
| `time.same_day EPOCH1 EPOCH2` | status 0 when both are the same local day |
| `time.between EPOCH START END` | status 0 when START <= EPOCH <= END |
| `time.duration SECONDS [OUTVAR]` | a compact duration such as `1d 2h 3m 4s` |
| `time.parse_duration STRING [OUTVAR]` | parse seconds, compact units or an ISO 8601 duration |
| `time.rel EPOCH [OUTVAR]` | `3 hours ago`, `in 2 days` or `now` |

`time.parts` and `time.partsutc` create or replace an `data.array.*` array with eight plain decimal
elements, no leading zeros:

| index | field |
|---|---|
| 0 | year |
| 1 | month, 1 to 12 |
| 2 | day of month |
| 3 | hour, 0 to 23 |
| 4 | minute |
| 5 | second |
| 6 | weekday, 0 is Sunday |
| 7 | day of year, 1 to 366 |

Missing key, an out-of-range field and a bad number all follow the library convention: return 0
with an empty value when a value is legitimately absent, 1 for a false predicate or an invalid
value, and 2 for a usage error such as a bad number or variable name.

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `now` (no extension) | bash 3.2 to 4.4, dash, ... | `ext.time.now_micro` (lib/ext: `date +%s%N` cut to microseconds, else perl `Time::HiRes`, else python3), one process per call (about 2 ms on macOS); when none has microseconds, `ext.time.now_sec` (whole seconds, status 1); when none works at all, empty and status 1 |
| `now.bash` | bash 5+ | `$EPOCHREALTIME`, no process; bash 4.3 and 4.4 source `now` |
| `now.zsh` | zsh | `$epochtime` from `zsh/datetime`, no process |
| `now.ksh` | ksh93 | `$(printf '%(%s %N)T' now)`: a builtin in `$(...)`, no process in ksh93 (about 50 us); microseconds cut from `%N` as text |
| `format` (no extension) | bash 3.2, `dash`, ... | `ext.time.format` (lib/ext): `date`, else perl `POSIX::strftime`, else python3, for the current time and for an arbitrary epoch |
| `format.bash` | bash 4.3+ | `printf '%(FORMAT)T'`; negative epochs fall back to perl |
| `format.zsh` | zsh | `strftime` from `zsh/datetime` |
| `format.ksh` | ksh93 | ksh's own `printf '%(FORMAT)T'` only where it agrees with strftime: local time with `TZ` unset, an epoch of 0 or more, and the conversions listed in the file (no `%k %l %P`, no widths, no `\` or `)`); UTC, any `TZ` and the rest go to `ext.time.format` (see Gotchas) |
| `stamp` (no extension) | bash 3.2-4.1, `dash` | one `ext.time.format` process per call; `%N` goes after a marker in the same format and its digits are cut to each `%f`/`%Nf` (zeros when the tool prints no digits, as perl and python3 do); holds `__time_stamp_fmt`, which turns `%f`/`%Nf` into a marker (or zeros) so a second's formatted text can be reused |
| `stamp.bash` | bash 4.2+ | `printf %()T`, bash 5's `EPOCHREALTIME` for the fraction (4.2-4.4: zeros); caches the last second's text per FORMAT and `TZ` (the conversion costs 100-200 us on macOS with `TZ` unset) |
| `stamp.zsh` | zsh | `strftime` and `epochtime` from `zsh/datetime`, nanoseconds; the same cache |
| `sleep` (no extension) | bash 3.2-4.0, `dash` | `ext.proc.sleep`: one `sleep` process, 3.5 ms or more for 0.001 (perl or python3 for a fraction the program does not take) |
| `sleep.bash` | bash 4.1+ | `read -t SECONDS` on a FIFO held open for reading and writing, so it never has data: no process (1.2 ms for 0.001).  Made in the first call (one mkfifo, one rm; the name is removed at once), moved to a high descriptor (250 down), and checked with `[ -p /dev/fd/N ]` before each read (bash's test looks at the descriptor, no process), so a file other code opened on its number after a subshell closed it is never read.  Data on the FIFO or an error: that wait goes to `ext.proc.sleep` and the next call makes a new FIFO.  Nothing is redirected per call (`2>/dev/null` costs about 20 us) |
| `sleep.zsh` | zsh | `read -t SECONDS` on a FIFO, as `sleep.bash` (1.2 ms for 0.001; `zselect`, tried first, counts hundredths and waited 10 ms).  zsh cannot move a descriptor above 9 to a number of its choosing, so each read is checked with `[[ -p /dev/fd/N ]]` and the FIFO's inode (`zstat`, zsh/stat) |
| `sleep.ksh` | ksh93 | `LC_ALL=C sleep SECONDS`: the builtin, no process (1.2 ms for 0.001).  The prefix because the builtin reads the locale's decimal sign: `0.1` is a bad number under de_DE |
| `date` (no extension) | every shell | a thin wrapper over `time.format '' FORMAT`; the old `date.bash` and `date.zsh` are gone |
| `parse` (no extension) | every shell | `ext.time.parse`: shlibs-owned `%Y %m %d %H %M %S` subset, then one `date`, perl or python3 process |
| `parseutc` (no extension) | every shell | the same wrapper with the UTC flag on `ext.time.parse`, one process |
| `parseiso`, `iso8601`, `partsutc` | every shell | pure shell, no processes; `partsutc` also holds the civil-calendar helpers |
| `parts`, `epochutc`, `add_days`, `add_months`, `add_years` | every shell | shell code on top of `format`/`epoch`/`partsutc`; the `add_*` functions call `epoch`, so one perl process per call |
| `epoch` (no extension) | every shell | `ext.time.epoch`: one process, `date`, else perl `Time::Local`, else python3; where `date` and python3 cannot do a year (before 1900 on macOS) perl answers |
| the remaining modules | every shell | pure shell, except `time.isdst` and `time.monotonic`, which use `ext.time.isdst` and `ext.time.monotonic` (perl, else python3), one process |

`formatutc` is a separate module but uses the `__time_format_impl EPOCH FORMAT OUTVAR UTC` function
defined by whichever `format` variant loaded.  Every variant defines that same function.
`parseutc` is the same: it calls `__time_parse_impl STRING FORMAT OUTVAR UTC`, defined by `parse`.
These two `__` functions are shared between the local and UTC implementations, not general-purpose
helpers; only `parseutc` and `formatutc` call them directly outside their own module.

## Decisions

- Local and UTC are separate names, not an option: `time.format`, `time.parse`, `time.parts`,
  `time.epoch`, `time.weekday`, `time.dayofyear` and `time.same_day` are local; the `utc` names are
  UTC.  `time.iso8601` and `time.parseiso` are UTC because ISO 8601 text without a zone is treated
  as UTC.
- `time.format` asks `ext.time.format`, which tries `date` first (`-d @EPOCH` on GNU, `-r EPOCH` on BSD; POSIX `date`
  has no portable "format this epoch" option), then perl and python3.  It is one process either way.
  The bash and zsh variants avoid that process for nonnegative epochs.
- bash's `printf '%(FORMAT)T'` treats `-1` as the current time and `-2` as shell startup time, so
  `format.bash` sends negative epochs to perl.  The empty epoch is a separate "now" flag and still
  uses the builtin.
- zsh's `strftime` writes its own newline when it prints.  `format.zsh` does not add another one.
- `time.parse` and `time.parseutc` ask `ext.time.parse`, which defines the format language itself:
  `%Y %m %d %H %M %S`, `%%` and literals, with fixed widths and no locale, zone or conversion
  specifiers.  The shell validates the fields and hands them to the provider as numbers, so no tool's
  `strptime` dialect reaches the caller.  The provider converts them with `date -d`/`-j -f`, perl's
  `Time::Local::timelocal`/`timegm`, or python3's `time.mktime`/`calendar.timegm` (the same three
  providers as `time.epoch`, cheapest first).  Years 1 to 9999 are possible when perl or python3
  answers; GNU date cannot do the oldest years and hands over.  `time.parseiso` stays pure shell and
  handles the full range without a process.
- `time.parseiso` accepts only the extended date form and these time forms: `HH:MM`, `HH:MM:SS`,
  optional `.fraction` after the seconds, and an optional `Z`, `+HH:MM`, `-HH:MM`, `+HHMM` or
  `-HHMM` zone.  A date and time may be separated by `T` or a space.  Fractions are dropped, so the
  result is whole seconds.  It rejects impossible dates and times.
- `time.epoch` and `time.epochutc` take the output variable as the seventh argument, not the fourth.
  Use empty hour, minute and second arguments when only the date and an OUTVAR are wanted:
  `time.epoch 2023 11 14 0 0 0 out`.
- `time.add_days` converts the local parts to a fake UTC base, adds `DAYS * 86400`, converts back
  to UTC parts and then interprets those parts in local time.  This keeps the local wall-clock
  time across an ordinary day boundary.  `time.add_months` and `time.add_years` also keep the local
  wall-clock time and clamp the day to the new month's length.
- `time.isleap` is a predicate (status 0/1); `time.between` includes both ends; `time.diff` is
  `LATER - EARLIER`.
- `time.duration` omits zero units and prints `0s` for zero.  `time.parse_duration` accepts plain
  seconds, compact units (`w`, `d`, `h`, `m`, `s`, case-insensitive), and ISO 8601 integer
  durations (`P1DT2H`, `PT1H30M`, `P1W`).  Fractions are rejected.
- `time.rel` uses the largest whole unit: seconds, minutes, hours, days, weeks or 365-day years.
  It has no months.
- `time.tzname` and `time.isdst` take `[EPOCH] [OUTVAR]`; with one argument that argument is an
  EPOCH, not an OUTVAR.  With no EPOCH they use the current time.
- `time.monotonic` uses perl's `CLOCK_MONOTONIC`, with python3's `clock_gettime_ns(CLOCK_MONOTONIC)`
  (or `monotonic_ns()` where that is absent) as fallback; on Unix both read the same clock.  It is only
  meaningful for comparing readings from that clock.  Library code sleeps with `time.sleep`, not `ext.proc.sleep`.
  In bash 4.1+, zsh and ksh93 it waits in the shell (Files, above).  Elsewhere it is `ext.proc.sleep`: the `sleep`
  program, and perl or python3 for a fraction that program does not take (POSIX requires whole seconds only); with
  none of them able to, the wait is rounded up to whole seconds, so it runs long, never short.
- A trapped signal can end `time.sleep` early in zsh and ksh93 (their `read -t` and builtin `sleep` return when the
  trap has run).  sh and bash 3.2 wait for the `sleep` program before running the trap, and bash's `read -t` runs it
  and reads on.  No caller needs the full wait: they poll or retry.

## Gotchas

- In bash, a plain `TZ=UTC0` assignment does not affect the `printf '%()T'` builtin; it must be
  exported or used as a command prefix.  Library code uses `TZ=UTC0 printf` for UTC.  Tests that
  need a local zone set `export TZ=...` explicitly.
- ksh93's `%()T` is not strftime(3): it has its own zone tables (America/Vancouver in November printed
  MST), and once it has formatted in `UTC0` it stays in UTC even after `TZ` changes again. So
  `format.ksh` uses it only with `TZ` unset and never for UTC, and `formatutc` and any set `TZ` take one
  `ext.time.format` process in ksh, as in `dash`.
- `time.now_ns` is derived from `time.now` and therefore has microsecond resolution: its last
  three digits are always zero.  Do not use it as a real nanosecond clock.
- The portable `time.now` is one process: `ext.time.now_micro` runs `date +%s%N` (macOS and GNU both have `%N`) and cuts
  it to microseconds, about 2 ms on macOS and 0.4 ms on a Linux VM; where `date` cannot, perl (4 ms) and then
  python3 (29 ms) answer.  The order is by measured cost (see lib/ext/DESIGN.md).  The perf tests of `time.now`
  and of what calls it (`time.seconds`, `now_ms`, `now_ns`, `rel`, `net.tcp.deadline`) have a budget of 25 ms in
  `bash3` and `dash`, the cost of one `date` process.
- The portable default runs one external process for an arbitrary `time.format` epoch, for
  `time.parse`/`time.parseutc` (date, perl or python3), for `time.epoch`, and for `time.isdst`/`time.monotonic`.  All of them
  go through lib/ext (`ext.time.*`): nothing in lib outside lib/ext starts `date`, `perl` or `python3` for a time.  These are
  not hot-path functions; use the output-variable form when the result is not going to a pipe.
- The civil-calendar helpers use POSIX shell arithmetic and floor division for negative day counts.
  Keep them in `partsutc` and import that module before using `parseiso`, `epochutc` or any of the
  calendar arithmetic modules.
- Local calendar arithmetic is not a full timezone library.  Around a DST change a wall-clock time
  may be ambiguous or may not exist; the platform's conversion decides.  `time.add_days` keeps the
  wall clock, but it cannot guarantee a unique epoch for every local time.
- `time.parse` accepts only the documented shlibs subset; an unsupported specifier returns 2, while
  text that does not match or names an impossible date returns 1, neither starting a process.  Use
  `time.epoch`/`time.epochutc` for raw calendar fields and `time.parseiso` for ISO 8601 text;
  `parseiso` supports years 1 to 9999 with no external process.
- `time.format` and `time.parse` never `eval` caller-supplied text; format and data travel through
  variables or environment variables.

## Tests

Every module has `test/unit/time/<function>.test.sh` with a `test_perf` test.  The suite uses
`TZ=UTC0` (exported) and the fixed epoch `1700000000` = `2023-11-14T22:13:20Z`; it also covers
negative epochs, early years, leap days, month clamping, invalid fields, OUTVAR validation and
ISO offsets.
The variants `format.bash`, `format.zsh`, `now.bash` and `now.zsh` are exercised through the
`format` and `now` tests; `__init__` is covered by importing the whole library. The `dash` target runs
`/bin/dash` against the defaults, and all of them pass.

```sh
test/run.sh time                 # bash, bash3, zsh and sh from test/shells.conf
test/run.sh -s 'bash bash3 zsh sh' time
```

At the time of writing all four shells pass 232 tests.  The tightest budgets are 100 us for the
pure-shell predicates, 250 to 500 us for small arithmetic and duration formatting, 1 ms for
`time.format` in bash/zsh, 50 ms for the portable `time.format` and `time.parse`, and 50 to
100 ms for calendar functions that combine several process-backed calls.

## Known bugs

None known.  The previous `time.date` variants were removed when it became a wrapper over
`time.format`; a backup is in `/tmp/shlibs-time-backup/`.
