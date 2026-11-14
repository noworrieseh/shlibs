# lib/cmd: commands in shell code

Functions that do what a standard command does, with that command's options where they make sense, so a
script need not start a process for it. `cat` and `wc` have a default file that runs the real command (POSIX
sh cannot do the job with builtins alone, usually because of NUL bytes) and bash and zsh files that do it in
shell code; `head`, `tail` and `grep` read with builtins in every variant; `stat` runs stat(1) except in zsh (zstat).
Adapted from `bash_data.sh` (`tb_cat`, `tb_wc`, `tb_mktemp`); `curl` and `wget` from bashcurl. `head`,
`tail`, `grep` and `stat` were `file.*` (lib/file, now removed) until they moved here, under the rule that
command emulations live in `cmd`.

| function | meaning | default | `.bash` (`.bash3`, `.zsh`) |
|---|---|---|---|
| `cmd.cat [FILE...]` | copy the files (stdin for none or `-`) to stdout, byte for byte; status 1 if one cannot be read, the others still copied | `cat` | `read -r -d ''` and `printf '%s\0'` |
| `cmd.wc -c\|-l\|-w [-v VAR] [FILE]` | one count, as wc gives it: bytes, newlines, or words (runs of non-white-space; a NUL is part of a word); only the number | `wc` | read in NUL-separated pieces; `-l` deletes all but newlines, `-w` lets word splitting count (zsh runs the bash code with `shwordsplit`, copied with `functions -c`) |
| `cmd.head [-n N] [-c N] [-v VAR] [FILE]` | first N lines (`-n`, default 10) or bytes (`-c`) | `read` loop with `__`-prefixed globals unset on return | `local`, `read -r`; zsh also `mapfile` |
| `cmd.tail [-n N] [-c N] [-v VAR] [FILE]` | last N lines or bytes | as `head` | as `head` |
| `cmd.grep [-i] [-V] [-q] [-c] [-n] [-F] [-v VAR] PATTERN [FILE]` | matching lines; PATTERN is an extended regex unless `-F`; `-i` ignore case, `-V` invert, `-q` status only, `-c` count, `-n` line numbers; stdin when FILE is left out | `read` loop | `[[ =~ ]]`, `optionuse nocasematch` for `-i` |
| `cmd.stat [-f FIELD] [-v VAR] FILE` | one field: `size` (default), `mtime`, `atime`, `ctime`, `mode` (octal as chmod takes it, setuid digit included: `4755`), `uid`, `gid`, `nlink`; a symlink is described itself | `stat(1)`, BSD `-f` or GNU `-c` syntax found on the first call (importing runs no process) | `.zsh`: `zstat -L`, no process (bash uses the default: the stat process is the cost) |
| `cmd.touch [-c] FILE...` | create missing files (`-c`: do not), set the times of existing ones to now | one file for every shell: `: >>` creates with no process; an existing file runs touch(1) | |
| `cmd.mktemp [-d] [-p DIR] [-v VAR] [PREFIX]` | create a new private file (`-d`: directory) `DIR/PREFIX.<pid>.<random>`; DIR defaults to `$TMPDIR`, then `/tmp`, PREFIX to `tmp` | one file for every shell | |
| `cmd.which [-a] [-s] [-v VAR] NAME...` | the executable each NAME runs, searched in `$PATH` (an empty entry is `.`); a NAME with a `/` is checked as it is; `-a` every match, `-s` silent; status 1 when one is not found | one file for every shell: `[ -f ]` and `[ -x ]` over `$PATH`, no process (`shlibs.which` runs the system `which`) | |
| `cmd.shlibs [OPTIONS] COMMAND` | the `shlibs` tool: the command line of the `shlibs` script (`list`, `info`, `add`, `remove`, `help`, `clean`), parsed with docopt from the usage in the script's header; the script runs it when run as a command | one file for every shell | |
| `cmd.curl [OPTIONS] URL` | a small curl on `http.fetch` (lib/http): `-X -H -d --data-raw --data-binary --data-urlencode -o -O -D -w -i -I -L -u -A -k --cacert -b -c --proxy --connect-timeout --max-time --tls -f -s -S -v`; short options bundle (`-sSL`), long ones take `--opt=val` | one file for every shell | |
| `cmd.wget [OPTIONS] URL` | a small wget on `http.fetch`: saves under the last path part (`index.html`), `-O -P -q -S -U --header --no-check-certificate --ca-certificate -T --max-time --max-redirect --proxy --tls` | one file for every shell | |

Results are printed, or stored with `-v VAR`. Status 0 ok; 1 a file cannot be read, or
`mktemp` could not create one; 2 bad option or arguments. `curl` and `wget` return the real commands'
statuses: 1 a failed transfer, 2 a usage error, and for an HTTP status of 400 or more, 22 (`curl -f`)
or 8 (`wget`, which still saves the body); messages go to stderr as `cmd.curl: ...`.

## Decisions

- **`curl` and `wget` are thin.** All HTTP work is lib/http's; these only map options and print results,
  so they run in every shell (sh needs `nc` for http and `openssl` for https). `--tls bash` (pure-bash
  TLS 1.3, bash 4.3+) needs `--cacert` or `-k` for curl; wget uses `$SSL_CERT_FILE` or a system bundle.
  `-d @FILE` drops CR, LF and NUL as curl does; `--data-binary @FILE` keeps every byte.

- **`mktemp` takes a PREFIX, not a template** with `XXXXXX`: BSD and GNU `mktemp` disagree on templates
  and defaults, and a prefix behaves the same everywhere. Each try runs `umask 077` and noclobber
  (`set -C`, which opens with `O_EXCL`) or `mkdir` in a subshell, so an existing name is never reused and
  the caller's umask and options are not touched; the subshell is its one process. Random parts come
  from `env.rand`.
- **`wc -w` and white space.** Carriage return, vertical tab and form feed are turned into spaces before
  splitting, because zsh does not treat them as white space in `IFS` and would make empty fields.
- **Counting is in bytes** (the C locale) in every variant, as `wc -c` and `-l` are.
- **`grep -V` inverts.** `-v` is taken by the output variable, as in every `cmd` function, so the inverted
  match is `-V`. This differs from grep(1), where `-v` inverts and `-V` prints the version: a link named
  `grep` to the `shlibs` script (below) is therefore not a drop-in grep for scripts that use `-v`.
- **Fixed from bash_data.sh:** `tb_cat` stopped printing the last part of the files after one it could
  not open.

Each one is also a command: a link to the `shlibs` script named after it (`ln -s .../shlibs wc`) runs
`cmd.wc` with the link's arguments (lib/shlibs/DESIGN.md).

## Known bug (marked `xfail_on` in test/unit/cmd)

The default `cmd.tail -c` drops the final newline when the file ends with one (seen on bash 3 and sh).

Tests: `test/unit/cmd` (the links in `shlibs.test.sh`; `head`, `tail`, `grep` and `stat` share the fixtures
in `_file_fixtures.sh`).
