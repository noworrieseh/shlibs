# lib/time: date and time

| function | meaning |
|---|---|
| `time.date FORMAT` | the current time formatted with strftime(3) FORMAT (`man strftime`), printed |

## Files (naming rule: see AGENTS.md)

| file | used when | what it is |
|---|---|---|
| `date` (no extension) | bash 3.2 to 4.1, dash, ksh, ... | `date "+$FORMAT"`: POSIX, one process per call |
| `date.bash` | bash 4.2+ and later (`SHLIBS_SHELL_INT=bash`) | `printf '%(FORMAT)T' -1`: no process |
| `date.zsh` | zsh | `strftime` from the `zsh/datetime` module (loaded when the file is sourced) |

`printf '%(fmt)T'` needs bash 4.2, but `SHLIBS_SHELL_INT=bash` means 4.3+, so bash 4.2 itself uses the
default. All variants define `__time_date` and print the same text.

## Tests

`test/unit/time/date.test.sh` (all shells) and `test/posix/str.sh` (the default).
