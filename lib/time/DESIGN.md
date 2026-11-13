# lib/time: date and time

| function | meaning |
|---|---|
| `time.date FORMAT` | the current time formatted with strftime(3) FORMAT (`man strftime`), printed |
| `time.now [OUTVAR]` | microseconds since the epoch, in OUTVAR or printed; status 1 when the clock only has whole seconds, 2 for a bad OUTVAR |

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `date` (no extension) | bash 3.2 to 4.1, dash, ksh, ... | `date "+$FORMAT"`: POSIX, one process per call |
| `date.bash` | bash 4.2+ and later (`SHLIBS_SHELL_INT=bash`) | `printf '%(FORMAT)T' -1`: no process |
| `date.zsh` | zsh | `strftime` from the `zsh/datetime` module (loaded when the file is sourced) |
| `now` (no extension) | bash 3.2 to 4.4, dash, ksh, ... | perl `Time::HiRes`, one process per call; without perl `date +%s` (whole seconds, status 1) |
| `now.bash` | bash 5+ | `$EPOCHREALTIME`, no process; in bash 4.3 and 4.4 (no `EPOCHREALTIME`) it sources `now` |
| `now.zsh` | zsh | `$epochtime` from `zsh/datetime`, no process |

`printf '%(fmt)T'` needs bash 4.2, but `SHLIBS_SHELL_INT=bash` means 4.3+, so bash 4.2 itself uses the
default. All variants define `__time_date` and print the same text.

`time.now` is the test framework's clock (`perf`, `assert_perf`, benchmarks), so a bug in it shows up
as wrong or skipped performance figures. `$EPOCHREALTIME` always has six decimals but its decimal
separator follows the locale, so `now.bash` keeps only the digits. Measured on macOS: about 10 us in
bash 5.3, 7.5 us in zsh, 6 ms (the perl process) in bash 3.2.

## Tests

`test/unit/time/date.test.sh` and `test/unit/time/now.test.sh` (all shells; `bash3` and `sh` run the
defaults).
