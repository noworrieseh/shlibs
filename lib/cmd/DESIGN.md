<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/cmd: standard commands in shell code

`cmd.*` are pure shell versions of standard commands, with those commands' options, so a script need not
start a process for them, and a link named after one to the `shlibs` script (`ln -s .../shlibs grep`) is a
drop-in for the command (lib/shlibs/DESIGN.md). They are not wrappers: a `cmd.*` never falls back to the
binary for an option it does not implement.

**No library calls lib/cmd.** `cmd.*` are for scripts and for the `shlibs` links: nothing in lib/ outside
lib/cmd names a `cmd.*` function or a `__cmd_*` helper, in a call or a `shlibs.import`
(test/unit/cmd/no_library_callers.test.sh; comments and DESIGN.md files may). A library uses the function
underneath, and where a command's work is something libraries need, that work lives in the library and
the `cmd.*` is a front end over it: `cmd.mktemp` is options, placement and messages over
`fs.file.mktemp`. What libraries use instead of the others: `fs.file.copyout FILE` for `cat FILE`,
`io.fd.copyall FD` for reading a descriptor to its end, `fs.file.read` for a file into a variable,
`fs.file.size` for `wc -c`, `regex.match` and `str.*` for `grep`. lib/cmd itself may call any library.

Three rules hold for every command:

- **Options are the command's own.** Same letters, same meanings, same output. Where BSD (macOS) and GNU
  differ, a `cmd.*` follows the flavour of the system it runs on (`__cmd_flavor`, from `sys.os`).
- **Unsupported is an error.** An option, form or specifier that is not implemented gives status 2 and a
  message `cmd.NAME: not supported: WHAT` on stderr. The binary is never run in its place.
- **`--var VAR` comes first.** `cmd.X --var VAR ...` (or `--var=VAR`) stores the output in VAR instead of
  printing it. It must be the first argument, so it can never be mistaken for one of the command's options
  (grep's `-v`, wc's `-w` ...). Read with `__cmd_takevar`.

## When a binary is run

Only in two cases:

1. **POSIX sh is the only limitation.** sh has no `read` that keeps NUL bytes or reads a byte count, so the
   default (sh) file checks the options and then runs the binary: `cat` and `wc` (NUL bytes), `head -c` and
   `tail -c` (byte counts). The bash and zsh files (bash 3.2 included) do the same work with builtins only. Regular
   expressions in sh go through `regex.match`, which for now runs awk (lib/regex/DESIGN.md).
2. **The stat translators.** `cmd.stat`, `cmd.bsdstat` and `cmd.gnustat` exist to translate stat's two
   syntaxes, and run the system stat (below).

Where no shell can do the job at all, the option gives status 2: `mktemp -d` outside zsh (no shell can make a
directory without mkdir; zsh has `zf_mkdir` in zsh/files). Setting a file's times is not such a case: no shell can do
it, but `cmd.touch` asks `ext.fs.settimes`, the one action in `lib/ext` that does (see below).

## Commands

| function | options | default (sh) | `.bash` (`.zsh`) |
|---|---|---|---|
| `cmd.cat [--var VAR] [-nbsu] [FILE...]` | `-n` number lines (`%6d\t`), `-b` number non-empty lines, `-s` squeeze empty lines, `-u` accepted; stdin for none or `-` | checks options, runs cat | pure shell, NUL-safe |
| `cmd.md5sum [--var VAR] [-btcz] [-c] [--tag] [--quiet] [--status] [--warn] [--strict] [--ignore-missing] [FILE...]` | MD5 checksums. Hash: `-b` (default, `*` before name), `-t` (space), `--tag` (`MD5 (FILE) = HEX`), `-z` NUL line end; stdin for none or `-`. Check (`-c`): read digest lines, `FILE: OK/FAILED`; `--quiet` only failures, `--status` nothing printed, `--warn`/`--strict` warn or fail on bad lines, `--ignore-missing` skip missing files. Parsed with docopt; hashing is delegated to `fs.file.md5` (8 KB chunks, stdin supported) | one file | |
| `cmd.wc [--var VAR] [-clw] [FILE...]` | lines, words, bytes in that order, all three by default; a total line for several FILEs. `--var` stores only the counts for one input ("3 5 20"), the table for several | checks options, runs wc | pure shell, no process |
| `cmd.head [--var VAR] [-n N \| -c N \| -N] [-q \| -v] [FILE...]` | first N lines (default 10) or bytes; `==> FILE <==` headers for several FILEs, `-q` never, `-v` always | read loop; `-c` runs head | builtins only |
| `cmd.tail [--var VAR] [-n [+]N \| -c [+]N \| -N \| +N] [-q \| -v] [FILE...]` | last N lines or bytes, or from N on with `+N`; headers as head. `-f -F -r -b` give 2 | ring of variables; `-c` runs tail | builtins only |
| `cmd.grep [--var VAR] [OPTION...] PATTERN [FILE...]` | `-G -E -F -e -i -y -v -x -w -c -l -L -n -h -H -o -q -s -m NUM`; BRE by default. `-r -A -B -C -f -P -z`, back references and the GNU escapes `\< \> \b \w \s` give 2, as does `-o` with `-v` or `-w` | one file for every shell, on lib/regex; fixed strings without `-i -w -o` use case patterns | |
| `cmd.mktemp [--var VAR] [-dqu] [-p DIR] [-t ...] [TEMPLATE...]` | trailing X's replaced by random characters; `-p ''` means `$TMPDIR`; `-t` as the system has it | options and messages over `fs.file.mktemp`; `-d` gives 2 | `.zsh`: `-d` allowed (`fs.file.mktemp` uses `zf_mkdir`) |
| `cmd.touch [--var VAR] [OPTION...] FILE...` | docopt, with the usage text at the top of the file as `--help`. Both: `-a -m -c -h -r FILE -t STAMP -d STRING`; BSD adds `-A ADJUST`, GNU `-f --time --no-create --reference --date --no-dereference --help --version`, and the options of the other family are illegal (status 1). Missing files are created with `: >>`; every time is set by `ext.fs.settimes` (one process; exact to the nanosecond: `-r` copies them, `-d` keeps its fraction). BSD reads options only before the first operand, and the last of `-r -t -d` wins (`__cmd_lastopt`); GNU reads them anywhere and refuses two sources (a `-d` with `-r` is allowed). BSD `-t` carries a field out of range into the next, as `mktime` does; GNU `-t` and every `-d` refuse it. `-d`: BSD `YYYY-MM-DDThh:mm:SS[.frac][Z]`; GNU `@SECONDS[.frac]`, `now`, `YYYY-MM-DD[ hh:mm[:ss[.frac]]]` with an optional `Z`, `UTC` or `+hhmm` / `+hh:mm`: any other GNU date string is status 2. Status 1 for what the real touch gives 1 (a failure, a bad time, a usage error); 2 for the unsupported or a link time no tool here can set | a plain operand list skips docopt (about 0.2 ms, no process for a new file); an option costs one docopt parse (5 to 25 ms by shell) | |
| `cmd.which [--var VAR] [-a] [-s] NAME...` | the executable each NAME runs, from `$PATH`; `-a` all matches, `-s` silent | one file, `[ -f ]` and `[ -x ]`, no process | |
| `cmd.stat [--var VAR] ARG...` | exactly the system's stat: `cmd.bsdstat` on macOS and the BSDs, `cmd.gnustat` elsewhere | runs stat | |
| `cmd.bsdstat [--var VAR] [-L] [-n] [-q] [-t FMT] -f FORMAT FILE...` | BSD syntax everywhere. Native: the real stat, every option. Elsewhere: `%p %Hp %Mp %Lp %Sp %HT %T %z %b %k %l %i %d %u %Su %g %Sg %N %Y %a %m %c %B` (`S` forms through `-t`), `%%` | runs stat (native) or formats one `__fs_file_statall` | |
| `cmd.gnustat [--var VAR] [-L] -c FMT \| --format=FMT \| --printf=FMT FILE...` | GNU syntax everywhere. Native: the real stat. Elsewhere: `%a %A %f %F %s %b %B %o %u %U %g %G %h %i %d %n %N %X %Y %Z %W %%` | as bsdstat | |
| `cmd.shlibs [OPTIONS] COMMAND` | the `shlibs` tool (`list`, `info`, `add`, `remove`, `help`, `clean`, `export SOURCE SHELL FILE`, `-c SCRIPT`), parsed with docopt. `export` is `shlibs.export` (lib/shlibs/DESIGN.md, "Standalone scripts"). `-c` runs SCRIPT with `eval` after importing every `lib.func` it names, because an alias made by `shlibs.import` on a line is too late for the rest of that line (`shlibs -c 'shlibs.import sys; sys.arch.name'`) | one file | |
| `cmd.docopts [OPTIONS] -h USAGE : ARGS` | the docopts-compatible command: parses ARGS against the docopt USAGE and prints the shell code for the result (`-A NAME`, `-G PREFIX`, `-V`, `-O`, `-H`, `-s SEP`, `--no-declare`, `--no-mangle`, `--debug`). Its own options are docopt's too, read from the usage block at the top of `lib/cmd/docopts` (`docopt.read -m cmd.docopts`). The code it prints is the docopts program's: scalars `NAME=value` and lists `NAME=('a' 'b c')`, which bash, zsh and ksh93 read; `-A` prints `declare -A NAME` and `NAME['key']=value`, which only bash 4+ reads (bash 3.2, dash and ksh93 have no `declare -A`, zsh keeps the quotes in the key). 64 for a usage error | one file for every shell | |
| `cmd.curl [OPTIONS] URL` | a small curl on `net.http.requests`: `-X -H -d --data-raw --data-binary --data-urlencode -o -O -D -w -i -I -L -u -A -k --cacert -b -c --proxy --connect-timeout --max-time --tls -f -s -S -v`, parsed with docopt (below) | one file | |
| `cmd.wget [OPTIONS] URL` | a small wget on `net.http.requests`: `-O -P -q -S -U --header --no-check-certificate --ca-certificate -T --max-time --max-redirect --proxy --tls -N`; recursive and mirroring on `net.http.requests.crawl`: `-r -l -m -np -nH --cut-dirs -e robots=off`, parsed with docopt (below) | one file | |

Status 0 ok; 1 as the command has it (a FILE that cannot be read, no match, nothing created); 2 a bad or
unsupported option or argument. A FILE that cannot be read does not stop the others, as with the commands.
`curl` and `wget` return the real commands' statuses. `curl`'s are the curl binary's (checked against
curl 8.7.1): 2 a usage error (an unknown option, a missing or blank value, a time limit that is not a
non-negative number, no URL), 26 a data file it cannot read (`-d @f`), then by net.http.requests'
`error_type` and `error_cause`: 1 an unsupported protocol (`InvalidSchema`), 3 a bad URL, 4 no TLS
engine (no ext TLS client, or no shell engine in this shell), 6 a host that does not resolve (`resolve`, where
something says so), 7 no connection, 28 a time limit, 35 a TLS handshake that failed, 43 a value the
client refuses that curl would send (a header with a line break, a method with whitespace), 47 too many
redirects, 52 an empty reply, 56 a failure while receiving, 60 a certificate that does not verify, 77 a
CA bundle that cannot be read (only when https needs it), 22 for `-f` and a status of 400 or more, 23
for output it cannot write. `wget`'s: 3 a file that could not be written, 4 a network failure, 5 a
certificate that could not be verified, 7 a malformed response, 8 an HTTP error, and with `-r`/`-m` the
lowest of those, as wget does; it tells the kind of failure from the response map's `error`, `error_type`
and `error_cause` (net.http.requests), or from the `failures` lines of net.http.crawl's result map.

## BSD and GNU differences followed

| command | BSD (macOS) | GNU |
|---|---|---|
| `cat -n`, `-b` | each FILE numbered from 1 | numbering runs across the FILEs |
| `wc` | every count right-aligned in 8 columns (`" %7d"`) | columns as wide as the largest count; one column for a single count of one FILE |
| `mktemp -t` | `-t PREFIX` makes `$TMPDIR/PREFIX.XXXXXXXX` | `-t` is a flag: TEMPLATE goes in `$TMPDIR` |
| `mktemp` default name | `tmp.XXXXXXXX` | `tmp.XXXXXXXXXX` |
| `stat` | `-f FORMAT` | `-c FORMAT` |

## The stat trio

`cmd.stat` is the system's stat: the same syntax and output as running `stat` here, so a link named stat
is a true drop-in. A script that needs one syntax on every system calls `cmd.bsdstat` or `cmd.gnustat`:
on the native system they run stat with every option; on the other they get the fields from one native
stat call (`__fs_file_statall`, lib/fs/file/statfield) and fill in the format themselves, giving 2 for any
specifier or option not in the tables above. `__SHLIBS_STAT_RENDER=1` forces the formatting path on the
native system too; the tests use it, and on macOS its output matches the real stat. For a single field by
name, the same on every system and with no process in zsh, use `fs.file.statfield`, `fs.file.size`,
`fs.file.mtime` or `fs.file.mode`.

## Helpers (`cmd._helpers`, internal)

- `__cmd_takevar "$@"`: reads `--var VAR` / `--var=VAR`; sets `__cmd_var` and `__cmd_shift` (0, 1 or 2).
- `__cmd_flavor`: sets `__SHLIBS_CMD_FLAVOR` to `bsd` or `gnu`.
- `__cmd_binary VAR NAME [ARG...]`: runs a binary and captures its output exactly (trailing newlines
  kept), into VAR or to stdout. The only way a `cmd.*` runs one.
- `__cmd_unsupported NAME WHAT`: the status-2 message.
- `__cmd_lastopt OUTVAR CHOICES VALUED MODE ARG...`: the one of the short options CHOICES (letters) that comes last among the
  ARGs, for options that override each other, which docopt cannot say (it returns which options were given, in usage
  order, not argument order). VALUED are the letters of the options that take a value, so that a value is not read as
  options; MODE `first` stops at the first operand (BSD getopt), `any` goes on (GNU); `--` stops; `--long` words are skipped.
  Used by `cmd.touch` for `-r -t -d` on BSD.

`cmd.real` (run the real command past a shlibs link) was removed; `__cmd_binary` replaces it inside lib/cmd.

## Decisions

- **`--var` replaces `-v VAR`.** `-v` is grep's invert and wc/head/tail have their own letters; a long
  option that must come first cannot clash with any of them. `cmd.grep -v` now inverts, as grep does (the
  old `-V` is gone).
- **One front end, per-shell cores.** `head` and `tail` parse options, headers and files once (default
  file); `.bash` and `.zsh` source it and replace only `__cmd_head_one` / `__cmd_tail_one`.
- **grep's regexes go through lib/regex**, the shared matcher: `[[ =~ ]]` in bash and zsh, awk in sh for
  now, so sh `cmd.grep` on a regex is slow (one awk per line) until a matcher in sh code is written.
  `regex.frombre` turns a BRE into an ERE; what an ERE cannot say gives 2.
- **`wc -w` and white space.** CR, VT and FF count as white space in every shell (zsh does not treat them
  so in `IFS`). Counting is in bytes.
- **`mktemp` safety.** Each try runs in a subshell with `umask 077` and noclobber (`O_EXCL`), so an
  existing name is never reused and the caller's umask and options are untouched. Random characters come
  from `rand.rand`.
- **`curl` and `wget` keep no state between calls**, as the binaries they emulate: `cmd.curl` and
  `cmd.wget` are wrappers that declare every variable of the call `local` (the helpers see them through
  the shells' dynamic scope), make the docopt maps (`__cmd_curl_args`, `_TYPE`, `_NAMES`) and their
  arrays (wget's `-H` headers and session options, curl's body bytes, curl's formats and request
  options) with `data.map.local`/`data.array.local`, run `__cmd_curl_main`/`__cmd_wget_main`, and
  undeclare them before returning, because those are globals in bash 3.2 and sh. The response map and
  any session (curl's for `-b FILE` or `-c`, wget's crawl's) are released and closed before the call
  returns, as is wget's crawl-result map. The usage text (`__cmd_curl_doc`, `__cmd_wget_doc`) is a
  constant read when the file is sourced. `test_no_state_between_calls` checks it.
- **`docopts` keeps none either**, in the same way: `cmd.docopts` is a wrapper that makes the maps and arrays of
  its two parses (its own options and the arguments') and of the key order local, and the `DOCOPT_*`
  settings and results docopt.parse reads and writes are locals of its main function, so the caller's `DOCOPT`
  maps and settings are never touched. It is run through a link named `docopts` to the shlibs script, as the
  others are: it has no loader of its own and sources nothing.
- **`docopts` is the docopts program (v0.6.4, in Go) in shell.** Both were run on the same arguments, about 50
  cases (not a unit test: the program is not installed everywhere). The help, `--debug`, the mangling and the code
  for the results are the program's, byte for byte; what differs, differs on purpose:
  - **Its own options are docopt's.** The usage block at the top of `lib/cmd/docopts` is the `--help` text (the
    program's, word for word; its first line is added in code, because `docopt.read` starts at `# Usage:`) and the
    usage its own options are parsed with, as `cmd.curl`'s are: read once, when the file is sourced
    (`docopt.read -m cmd.docopts`), so it must stay one unbroken run of comment lines and follows docopt's rules
    for help text. They are parsed options-first, so the `:` ends them: `<argv>` comes back whole (even `--debug`
    or `-A`) and is re-quoted with `str.squote` into the `"$@"` of a second parse, the arguments'. Both use
    `--var` maps of their own and `docopt.repeat=error`, whatever the caller's `docopt.var` and `docopt.repeat`.
  - **Answered before the parse**: `-h`, `--help`, `-V` or `--version` as the only argument (docopt cannot make
    an option's value optional). With no argument it prints the help and returns 0; the program prints an
    error. `-V` prints `cmd.docopts shlibs v0.1.0`, not the program's build banner.
  - **A usage error is docopt's**: `docopt: MESSAGE` on stderr, status 64, nothing on stdout. The program prints
    code instead, `echo '...' >&2; exit 64` with its own status 1, so `eval "$(docopts ...)"` ends the caller; that
    is not copied. Likewise a name that is no variable (`-A 1x`) is a message on stderr and status 1, where the
    program prints text on stdout with status 0, and help or version text missing from stdin is a usage error,
    where the program panics. A help or version request in ARGV is the program's code, `echo '...'; exit 0`.
  - **Mangling and its errors are the program's**: `<x>`, `-x` and `--x` give `x`, every `-` is `_`, `-` is
    `PREFIX__` and `--` is `PREFIX___`, and `--` is skipped without `-G`. A name that is no variable, `-` without
    `-G`, and two keys with the same name are `docopts:error: Print_bash_global:...` with status 1 (the message
    names the first key that had the name). Nothing is printed unless every name is good, so an `eval` never
    runs a part of the output.
  - **stdin**: `-h -`, `-V -` and `-s SEP` are read by `data.heredoc`; the newlines around the separator belong
    to neither text; a terminal on stdin is a usage error, not a wait.
  - **Output order is fixed**: the keys in byte order, a list's elements and then its length where its name
    sorts (`__cmd_docopts_sorted_keys`, with `data.array.sort`), so every shell prints the same text. bool and int
    values are bare, str values single-quoted (`str.squote`), None empty.
  - **The code needs native arrays in the caller's shell**, as the program's does: a list is `NAME=('a' 'b c')`
    (bash, zsh and ksh93 read it; dash does not, and ksh93 makes `NAME=()` a compound variable, not an empty
    array), and `-A` is `declare -A NAME` and `NAME['key']=value`, which only bash 4+ reads (bash 3.2, dash and
    ksh93 have no `declare -A`, zsh keeps the quotes in the key). `--no-declare` leaves out the `declare -A`.
  - **`--debug`** prints the program's layout: its own options (`<nil>` for one not given, `-` as given for
    stdin, `doc` the help it has and `bash_version` the version text), then, when the arguments parsed and no
    help or version was asked for, the results by key in byte order and a line of 40 dashes, then the code.
    A usage error comes after the first part only.
  - **Cost**: two docopt builds a call (the cache keeps one DOC), 27 to 50 ms in a shell that has shlibs
    loaded; about 0.12 s as a command, and 0.3 s in ksh93, which rewrites each file it reads
    (lib/shlibs/DESIGN.md, "ksh").

  Tests: `test/unit/cmd/docopts.test.sh`. The ones that evaluate a list skip `dash`, the empty list skips ksh93,
  and the ones that evaluate `-A` skip bash 3.2, zsh, sh and ksh93.
- **`curl` is an adapter on `net.http.requests`.** It knows curl's options and the client's documented
  option keys (lib/net/http/requests/request), nothing of the client's internals:
  - **Formats** (`__cmd_curl_formats`, docopt.validation): only what the curl binary checks while it
    reads its options, so `cmd.curl` refuses nothing curl accepts: blank values (`-X ''`, `-o ''`, `-D ''`;
    `-w ''` is allowed), time limits (`unumber`), `--tls` (`enum:shell|ext`), the data files of `-d @f`,
    `--data-binary @f` and `--data-urlencode n@f` (`fn:` checks; status 3 becomes curl's 26), and
    pathnames for `--cacert`, `-b` (`'glob:*=*' file`: a cookie string, or a file read when it exists)
    and `-c`. A CA bundle is opened only when https needs it (77 then), an output file only when it is
    written (23 then), as curl does.
  - **Processing**: each option in usage order is checked against its formats, then a `case` branch
    sets the request's options map (`--max-time` -> `timeout`, `--location` -> `allow_redirects`, `-k` ->
    `verify false`, `--cacert` -> `verify FILE`, `--tls` -> `engine` ...) or curl's own setting (`-o`,
    `-D`, `-w`). curl's defaults where requests' differ: `allow_redirects false`, `max_redirects 50`, its
    `User-Agent`, and `Content-Type: application/x-www-form-urlencoded` for a body (unless `-H` gives one).
  - **Everything the client knows stays the client's**: header and method checks (curl's 43 when it
    refuses), time-limit checks, `$CURL_CA_BUNDLE` (requests' `trust_env`), the shell engine's CA bundle,
    proxies without a scheme. curl maps the response's `error_type`/`error_cause` to its status and
    renders the response map for `-o -O -D -i -I -w -f`.
  - **Cookies**: `-b NAME=VALUE` is the request's `cookies`; `-b FILE` (when it exists) and `-c FILE`
    use a session of the call's own (`net.http.requests.loadcookies`/`savecookies`), closed afterwards.
    A jar that cannot be written is a warning, as in curl.
- **`curl` parses with docopt.** The usage block in `lib/cmd/curl` is the parser and the `--help` text
  (read once, when the file is sourced). It parses with `--var __cmd_curl_args` (its own maps, whatever
  the caller's `docopt.var`), `docopt.repeat=last` (curl's rule: `-X GET -X POST` is POST) and
  `DOCOPT_NO_HELP=1` (`-h`, `--help`, `--version` are ordinary flags, so they never exit the caller).
  docopt's usage-error status 64 is returned as curl's 2; its messages are docopt's
  (`docopt: unknown option: --bogus`) and are printed even with `-s`, as curl prints its usage errors.
  docopt also gives what the old loop did not: attached values (`-ofile`, `-XPOST`), bundles with a value
  last (`-sSLo file`), unique long-option prefixes. Differences from curl that remain:
  - **Data order.** The `-d`, `--data-raw`, `--data-binary` and `--data-urlencode` pieces are joined with
    `&` grouped by option, in that order, each option's pieces in the order given; curl keeps the
    command-line order across options. A form body is a set of name=value pairs, so this rarely matters.
    Where it does (a name repeated across options, a body that is not a form, a signature over the exact
    bytes), give every piece with the same option, or the whole body as one piece (`-d 'a=1&b=2'`,
    `--data-binary @body`).
  - **Several URLs**: the last one is fetched; curl fetches each.
  - `--tls-engine`, an undocumented alias of `--tls`, is gone.
  Cost: a cached parse is 10-15 ms on the Linux VM (`cmd.curl` to a local server: 11 ms with the old loop,
  25 ms now); the first call in a shell also builds the parse (about 60 ms there). See
  lib/docopt/DESIGN.md, "The cache".
- **`wget` parses with docopt** too, the same way as `curl` (`--var __cmd_wget_args`, `docopt.repeat=last`,
  `DOCOPT_NO_HELP=1`, status 64 returned as 2; unknown options are docopt's `docopt: unknown option: -x`).
  `-h` and `--version` win over everything else, before any value is checked. The values are then checked
  by `docopt.validation` (`__cmd_wget_formats`; a failure is status 2, `cmd.wget: option --tls: expected
  one of shell, ext`): `str` for `-O -P --proxy` (a blank value is refused), `uinteger` for
  `--max-redirect` and `--cut-dirs`, `enum:inf` or `uinteger` for `-l`, `enum:shell|ext` for `--tls`,
  `infile` for `--ca-certificate` (a bundle that cannot be read is refused at once, unlike curl's `file`),
  and `fn:` checks for `-U`, `--header` (no line breaks, a colon), `-T` and `--max-time` (the seconds
  net.http.requests takes: `unumber` would let `1e3` and `+5` through to fail later), `-e` and `-n`.
  `docopt.iter` and `docopt.next` then walk the options that were set and turn each into wget's own
  setting; `-l` is applied after the walk so that it wins over `-m` wherever it is given.
  `-np` and `-nH` are what they are in wget: `-n LETTERS`, a short option whose value is a set of letters
  (`-nH`, `-np`, `-nHp`; `-rnHp` bundles), `H` for `--no-host-directories` and `p` for `--no-parent`; any
  other letter is status 2. `--header` and `-e` are lists. New with docopt: attached values (`-Ofile`),
  bundles (`-qO file`), options after the URL, unique long-option prefixes. Output is written with
  `fs.file.copyout`, not `cmd.cat`.
- **`--tls ENGINE`** in both commands is net.http.requests' `engine`: `shell` (lib/net/tls, in bash 3.2
  included, zsh and dash/sh) or `ext`. With no `--tls`, both use the shell engine. An https proxy
  is passed to `ext.tls`'s CONNECT with that engine, and made by the shell engine itself (`net.tls.open`'s
  PROXY: its own CONNECT, no relay process) with the shell engine; a time limit is not possible for the shell engine, so `--max-time` or
  `--connect-timeout` with https needs `--tls ext` (otherwise curl 43, wget 1). Plain http through a proxy works with
  either engine.
  Without `--cacert`/`--ca-certificate`, requests takes `$REQUESTS_CA_BUNDLE` or `$CURL_CA_BUNDLE` as
  the CA bundle with either engine; the shell engine has no trust store, so without either the bundle
  comes from `net.tls.cabundle` (`$SSL_CERT_FILE`, then the usual places), and ext uses the external client's own.
  The old name `bash` is gone (status 2, unsupported TLS engine).
- **`curl` and `wget` in /bin/sh** need external programs, as lib/net does there: `nc`, `ncat` or `socat`
  (the setting `net.tcp.tool`) for the TCP stream; an external TLS client is only needed for `-T ext` or the
  test server, not for the shell TLS engine. lib/net/tcp/DESIGN.md, "What /bin/sh needs".
- **dash details in the front ends.** `cmd.shlibs` uses `[ $# -gt 0 ]` rather than `(( $# ))`: dash has
  no arithmetic command and would try to run the count as a command. Writes to a destination that may
  not exist (`-o`, `-D`, `-c`, wget's `-O`) run in a subshell with `2>/dev/null` *before* `>FILE`, so
  dash reports a status instead of ending the script. The loader compares a link with the real
  `shlibs` script by file identity (`-ef`), so `ln -s shlibs wc` dispatches to `cmd.wc` in dash too.
- **`curl` and `wget` are thin**: all HTTP work is lib/net/http/requests'. `wget -r` and `-m` only map their options
  onto `net.http.requests.crawl` (see lib/net/http/requests/DESIGN.md); `-O` and `-S` are refused with them. A saved file gets
  the server's `Last-Modified` time, with or without `-N`, as wget does.

Tests: `test/unit/cmd` (the links in `shlibs.test.sh`; `head`, `tail`, `grep` and `stat` share the fixtures
in `_file_fixtures.sh`). All `cmd` tests run under `dash`; the `curl` and `wget` network tests need
python3 for the local server and a TCP connector in sh, and run both HTTPS engines there.

## Checking against the real commands (`test/cmddiff.sh`)

The unit tests pin what each command does; `test/cmddiff.sh [-f bsd|gnu] [-s SHELL] [-q] [-n] [CMD...]` checks that it does
what the real command does. For each line of `test/diff/CMD.cases` (arguments, in shell quoting) it runs `cmd.CMD` and the
real command in fresh copies of the same fixtures and compares stdout, stderr, the status and the directory afterwards (names,
sizes, access and modification times to the microsecond). `-f gnu` compares with the GNU tools under their `g` prefix
(`gtouch`, `gstat`, ...) where the system's own are BSD. Only the differences are printed. A `#msg` line in a case file marks
cases whose usage-error wording may differ (a usage error is docopt's message), and `#bsd` / `#gnu` sections run in that
flavor only. A command is done when its cases show no difference that is not listed here as intended: for `touch`, a GNU
`-d` string outside the forms above (the real touch takes any `date(1)` string; here it is status 2) and the wording of usage
errors. The harness takes a minute or two a flavor and runs in the background in a shell with a short tool timeout.
