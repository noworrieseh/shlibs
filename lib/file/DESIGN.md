# lib/file: reading files

`file.head`, `file.tail` and `file.grep` read files with shell builtins (no `head`, `tail` or `grep`
process) and take options like the commands they replace. `file.stat` runs `stat(1)`. A result is
printed, or stored with `-v VAR`, which avoids a subshell on hot paths.

| function | options | meaning |
|---|---|---|
| `file.head [-n N] [-c N] [-v VAR] [FILE]` | `-n` lines (default 10), `-c` bytes | first lines or bytes |
| `file.tail [-n N] [-c N] [-v VAR] [FILE]` | same | last lines or bytes |
| `file.grep [-i] [-V] [-q] [-c] [-n] [-F] [-v VAR] PATTERN [FILE]` | `-i` ignore case, `-V` invert, `-q` quiet (status only), `-c` count, `-n` line numbers, `-F` fixed string | matching lines; PATTERN is an extended regex unless `-F`; reads stdin when FILE is left out |
| `file.stat [-f FIELD] [-v VAR] FILE` | FIELD is `size` (default), `mtime`, `atime`, `ctime`, `mode`, `uid`, `gid` or `nlink` | one stat field |

Status: 0 ok, 1 file missing (or no match for `grep -q`), 2 bad option or arguments.

## Files (naming rule: see AGENTS.md)

The default (no extension) is the portable version: it uses `__`-prefixed globals and unsets them on
return, because POSIX sh has no `local`. `.bash` and `.zsh` use `local`, `read -r`, `[[ =~ ]]` (and
`optionuse nocasematch` for `-i`), and in zsh the different parameter-expansion forms. All variants are
meant to give the same output. `file.stat` picks the BSD (`stat -f`) or GNU (`stat -c`) syntax once, when
the file is sourced.

## Known bug (marked `xfail_on` in test/unit/file)

The default `file.tail -c` drops the final newline when the file ends with one (seen on bash 3).

Tests: `test/unit/file`, with fixtures in `_fixtures.sh`.
