# Shell implementation notes

shlibs has one public API and one source tree, but five shells are tested. The shell differences are
kept in the loader, in per-shell implementation files, and in a small number of documented helpers.
This file is the map of *how*; `AGENTS.md` is the rulebook for changing code, and each
`lib/<library>/DESIGN.md` records the decisions for that library.

## The shells

| test name | interpreter | `SHLIBS_SHELL` | `SHLIBS_SHELL_INT` | implementation files |
|---|---|---|---|---|
| `bash` | `/opt/homebrew/bin/bash` (5.x) | `bash` | `bash` | default, `.bash` |
| `bash3` | `/bin/bash` (3.2 on macOS) | `bash` | `bash` | default, `.bash` with version guards |
| `zsh` | `zsh` 5.9 | `zsh` | `zsh` | default, `.zsh` (sometimes sourcing `.bash`) |
| `dash` | `/bin/dash` | `dash` | `dash` | default, `.dash` |
| `ksh` | `/bin/ksh` (ksh93u+ 2012 on macOS) | `ksh` | `ksh` | default (rewritten as it is read), `.ksh` |

`SHLIBS_SHELL` is the real shell. `SHLIBS_SHELL_INT` is the *implementation* selector: which
`NAME.<INT>` file to load. They differ in two places:

- **dash:** `SHLIBS_SHELL=dash`, `SHLIBS_SHELL_INT=dash`. The `dash` target is real dash, not bash in
  POSIX mode (see `test/shells.conf`).
- **bash POSIX mode:** `SHLIBS_SHELL=bash`, `SHLIBS_SHELL_INT=dash`. `shopt -q`/`$SHELLOPTS` puts
  `posix` in `SHELLOPTS`, so bash running as `sh --posix` gets the portable files. This is still
  supported, but it is not the `dash` test target.

ksh93 runs the core (lib/shlibs), data.array, data.map, str and var, and every other library whose tests
pass there; `skip=` in `test/shells.conf` lists the libraries and modules not ported yet (see "ksh" below).

## How the loader picks code

`./shlibs` detects the shell, sets the variables above, sources the bootstrap (`lib/shlibs/install`
and `lib/shlibs/import`), then imports the `shlibs` library. `shlibs.import NAME`:

1. maps dots to directory separators (`data.map.get` → `lib/data/map/get`);
2. tries `NAME.$SHLIBS_SHELL_INT` first (for example `get.bash`, `get.zsh`, `get.dash`);
3. otherwise sources the extensionless default;
4. sources a directory's `__init__` when the name is a library;
5. creates an alias from the public name to the file's internal function, normally
   `data.map.get` → `__data_map_get`. A file can override the target with `SHLIBS_ALIAS`.

All variants of a module define the same internal function name. There is no dispatch call on hot
paths: the alias is expanded by the shell when the caller's code is parsed. That is why imports go
at the top of a script or module — a function body parsed before the import cannot see the alias.

A module whose alias already exists is imported only once. Library directories have no alias of
their own, so an `__init__` may be sourced more than once; it imports only the missing modules.
`lib/shlibs/_aliases` tables (used by `lib/m`) are the other source of names. `shlibs.aliases` reads
those tables in dash with the same POSIX code as the other shells. The deprecated `shlibs.map` now
generates `DEST "$@"` with a quoted expansion, so a mapped function keeps arguments containing spaces in
every shell (it used to split them in bash and dash).

### What must stay in the default

The extensionless file is the contract. It must not test for a shell or use syntax only one shell
accepts. New syntax belongs in a per-shell file or in `shell.compat`. The one project-wide
exception is `local`: bash, zsh, dash and busybox have it, ksh93 does not. Under `dash`, process
substitution is unavailable even when the interpreter is bash POSIX mode, so read command output
from a here-document instead.

Public names are aliases, not function calls. Library code calls `data.map.get`, `str.trim`,
`shell.retvar` and so on, never `__data_map_get`. Call an internal name directly only when there is
no alias (a private helper, a function in the same module, a lazy import inside a function body, or
a place that needs the function's *name* rather than a call).

## bash 5.x

The `.bash` files can use the native features of modern bash: indexed and associative arrays,
namerefs (`local -n`), `[[ ]]`, `printf -v`, `${x@a}`, `${x,,}`/`${x^^}`, process substitution and
`exec {fd}<>`. Native `data.array.*` and `data.map.*` implementations are used here.

Version-dependent features are handled at source time, not per call:

- A file whose whole approach needs bash 4.3+ (for example `lib/data/map`, the fast crypto) starts
  with `if shlibs.bashbefore 4 3; then return 1; fi` (the loader then uses the default).
- A file with one version-varying feature uses an `if shlibs.bashbefore ...` inside the file
  (`map/ismap.bash`, `net/tcp/open.bash`, `shlibs/printf.bash`).

`printf -v` is the output-variable primitive (`lib/shlibs/printf.bash`). `time.now` reads
`$EPOCHREALTIME` with no process (bash 5 only; older bash uses the portable `perl Time::HiRes`
default). `$EPOCHREALTIME` uses the locale's decimal separator, so the code keeps digits only.

Performance shape: a simple command, assignment, loop iteration or function call costs a few
microseconds; arithmetic inside one `((...))` is much cheaper. Compute-heavy code therefore puts
many operations in one arithmetic command. Long strings are the exception — `${s#*pat}`,
`${s:i:n}` and expansions of a large variable are expensive, so keep searched strings short and
append rather than rebuild.

## bash 3.2 (`bash3`)

`SHLIBS_SHELL_INT` is still `bash`, so `.bash` files load. Every `.bash` file must either work here
or hand over to the default with `shlibs.bashbefore`. There are no associative arrays, namerefs,
`${x,,}`, `declare -g`, or `exec {fd}<>`; `printf '%(fmt)T'` needs 4.2.

Consequences in the libraries:

- `lib/data/map` emulates associative arrays with ordinary variables and buckets. Buckets exist
  because bash 3.2's string searches are quadratic: removing a literal prefix from a 3000-key table
  took about 856 ms, while `case $s in *pat*)` stays cheap.
- `lib/data/array` uses native indexed arrays (they exist), but `isarray` uses `compgen` rather than
  `${NAME@a}`.
- Portable crypto defaults use `eval` copies instead of namerefs. They are full implementations,
  but slower than the 4.3+ files.
- Passing thousands of words in `"$@"` to many function calls is quadratic in bash 3.2;
  `lib/str/split` moves them into an array first.
- `${a[@]:i:1}` turns a newline in the element into a space when unquoted; read `${a[i]}`
  instead (`data/array/remove_at.bash`).

`time.now` uses the portable default: one `perl -MTime::HiRes` process per reading.

## zsh

zsh 5.9 has native arrays, associative arrays and `${(P)NAME}` indirection, but many details differ
from bash:

- Arrays are 1-based unless `ksh_arrays` is set. Library `.zsh` files that expand arrays use
  `setopt localoptions noksharrays`; `shell.compat` sets `ksh_arrays sh_word_split typeset_silent`
  locally so bash-style code runs unchanged.
- Unquoted `$var` does not word-split. Field splitting needs `${(@ps:,:)s}` (see `str/split.zsh`).
- `[[ -n $x ]]`, not `[[ $x ]]`; `${s:$i:1}`, not `${s:i:1}` with a variable whose name looks
  like a modifier; `8#7777`, not `07777`, for octal.
- Locals named like special parameters (`status`, `path`, `aliases`) break things.
- `set -A name --foo bar` drops a first word starting with `-` under `ksh_arrays`; assign with
  `name=(...)`.
- Quotes do not protect `/` in `${x//pat/rep}`; put such a pattern in a variable and escape a
  leading `#` as `\#`.

### zsh arithmetic

zsh arithmetic is a frequent source of crypto bugs:

- Its default precedence is not C's: `<<`, `>>`, `&`, `^`, `|` bind more tightly than `*` and `+`.
  Use `setopt localoptions cprecedences` in a `.zsh` file that relies on C precedence.
- A bare expression variable that is not the last operand of a comma list is evaluated late:
  `((A, B))` runs `B` first. Write `((0+A, B))`.
- One expression holds only about 100 operands of a comma list. `__crypto_zchunk`
  (`lib/crypto/util.zsh`) cuts generated expressions into pieces.
- A literal or array element of 2^63 or more is "number truncated" (bash wraps). For constants and
  one-time conversions use `m.fix.toword`, `m.fix.fromword` and `m.fix.wordfix`.

`lib/crypto/util.zsh` also contains the porter that rewrites the `.bash` files of `crypto.asn1`,
`crypto.sig` and `crypto.x509` for zsh when they are sourced. It converts namerefs to local copies
with write-back, changes `${!NAME}` to `${(P)NAME}`, adds C precedence, and groups long generated
expressions. Those modules have one implementation to maintain for bash and zsh.

zsh slows every function call as the number of variables in the shell grows, so designs with one
global per record are expensive. `lib/json` keeps a document in one map in zsh for this reason.
`time.now` reads `$epochtime` from `zsh/datetime`, with no process.

## sh (`/bin/dash`)

This is the POSIX target. The `.dash` file is tried before the default; where a module has no `.dash`
file, the extensionless default is used. Dash is stricter than bash POSIX mode, so a default that
only works when bash accepts `local -a` or `((...))` is not enough to enable its tests under `dash`.

What dash does not have:

- native arrays, `[[ ]]`, `(( ))`, `$'...'`, `${x//...}`, `${x:i:n}`, `printf -v`, process
  substitution, or `+=` on arrays;
- a comma operator in arithmetic, or evaluation of an expression held in a variable:
  `$((1,2))` is a syntax error and `x='a=1,b=2,3'; $((x))` fails. Dash does accept `?:` and compound
  assignment inside one `$(( ))`. Generated hot loops use a string of semicolon-separated assignments
  and one `eval` instead (`lib/crypto/hash/sha256/_blocks.dash`);
- a way to tell a sourced file from the script that sourced it. A script sets `SHLIBS_SOURCED=1`
  before `. PATH/shlibs`; otherwise the loader treats files named `shlibs`, `curl` or `wget` as
  commands, and checks any other `$0` against the real script with `-ef` so a link with any name
  (`ln -s shlibs wc`) is a command too.

`local` is used in defaults by project exception. `shlibs.hasfunc` and `shlibs.getfunc` have dash
branches; `shell.option.enable` handles `set -o` options (there is no `shopt`).

Two redirection rules matter in network code. A failed redirection on a compound command inside
`if ! { ...; }` ends dash, so probes run in a subshell and the caller checks its status. Dash's
`exec` accepts only descriptors 0 to 9 before `<` or `>`; `lib/net/http/requests/_fd.sh` therefore chooses
from 3 to 9 instead of the default's 10 to 255. When a write's destination may not exist, redirect
stderr *before* stdout (a failing stdout redirection is reported before a later `2>/dev/null` is
applied), as in `lib/net/http/requests/save.dash`.

External commands read ahead. Most of them (`od`, `head`, `cut`, `sed`, `awk`, `cat`, `tr`) read their
input through stdio, which fills a buffer with everything already available, so given a descriptor
that the shell keeps using they consume more than they print, and the rest is lost when they exit.
On a regular file the offset may move past what was printed; on a pipe, FIFO or socket the bytes are
gone. `od -N 5` on macOS took a TLS record header *and* the record behind it, and the next read
waited forever: the dash `net.tls` and `curl`/`wget` hangs. Use such a command on a shared stream only
when it may read to the end (`cat <&"$1" >"$2"` in `lib/net/tcp/capture.dash`). To take an exact count and
leave the rest, use `dd bs=K count=1`, one `read(2)` of at most K bytes, repeated while a pipe returns
fewer (`lib/net/tcp/recv.dash`), or `dd bs=1 count=N` (the `recv` default). In bash and zsh the
builtins `read -n`/`read -k` read only what they are asked for. `test_recv_does_not_read_ahead` in
`test/unit/net/tcp/open.test.sh` sends two records in one write to catch a reader that takes more.

### Byte arrays and maps in sh

Portable code never uses native arrays. `data.array.*` stores an array in ordinary variables:

```sh
NAME__a_n=3       # element count
NAME__a_0=72      # elements
NAME__a_1=105
NAME__a_2=...
```

`data.map.*` has a similar emulation with buckets (`NAME__tab`, `NAME__n`, `NAME__t<B>`,
`NAME__itemN_k`, `NAME__itemN_v`). `data.bytes.fromhex` and the rest of `data.bytes.*` read and write
that proxy form. `lib/crypto/util.dash` names the bridge used by the portable crypto ports:
`__crypto_na_in`/`out` copy proxies, `__crypto_na_sync` is a no-op, and `__crypto_na_fromhex`,
`__crypto_na_tohex` and `__crypto_na_eq` wrap `data.bytes.*`.

Every array element is a variable, and that costs more than the array's own operations: dash keeps its variables
in a small table, so every variable access slows down as variables are added, and the number of variables alive
slows everything else. With 16,384 other variables in the shell, a `data.array.get` on a small array takes 100 us
instead of 33, and one AES block 16 ms instead of 1.4 ms (39.8 ms with 49,152). Keep large data in a string or
a list of words (`set -- $words`, `for x in $words`) and make an array only for what must be indexed: `net.tls`
decrypts its records as lists and never makes a 16 KB array (lib/net/tls/DESIGN.md, "Records as lists"). The
portable `data.array.slice` and `concat` copy one element per assignment, which is linear, where `set -- "$@" x`
in a loop copies the whole list each time (GUIDE.md).

`data.array.local` cannot make several proxy variables local in dash; it creates or clears a global
array with the same name. Working arrays therefore use fixed, module-prefixed names and are cleared
on every call. In every shell, only `data.array.global` and `data.array.local` create an array; every
other function, in every module, refuses a name that is not already one (status 2), so the same
caller fails the same way in dash, bash and zsh instead of creating a global in one and not another. `data.array.sort` calls `sort(1)` in the C locale (one process); it is meant for short
lists. `str.lower` and `str.upper` use `tr` for non-ASCII text, run in a UTF-8 locale.

`shlibs.printf` is a shell-code formatter in sh, so formatting into a variable costs no subshell.
Floating conversions (`%e`, `%f`, `%g`, `%a`) still use the real `printf` in a subshell. `time.now`
uses `perl Time::HiRes`; without it it falls back to whole seconds and the performance tests are
skipped. `SHLIBS_SHELL_VERSION` comes from `$DASH_VERSION`.

### Numbers in sh

`lib/m` uses its portable defaults here: all 515 `m` tests, including the performance tests, run
under `dash`. There is one syntax variant, `lib/m/fix/_fix.dash`, for the representation of -2^63.
bash and zsh store that value as the expression `(-9223372036854775807-1)` (zsh refuses the literal
and both shells evaluate expression text held in a variable); dash clamps a pasted literal and does
not evaluate such text, so it stores the number that `$(( -9223372036854775807 - 1 ))` produces.
`__m_fix_minword` is the single place that chooses, and `m.fix.toword`, `m.fix.wordfix`, the `_fast`
variants and a saturated MIN all call it. Tests check the representation through arithmetic, so the
same API and results hold in every shell.

The other dash incompatibilities are local: `__m_flt_bitlen` uses six `[ ]` tests instead of one
comma expression, and the alias targets `__m_fix_arith`, `__m_flt_arith`, `__m_flt_conv` and
`__m_dec_vargs` check their argument count before `shift` (dash exits on a failed `shift`). In the
performance run, `m.fix.add i8 100 27 r` took 44 us in dash (156/178/88 us in bash/bash3/zsh),
`m.fix.add_fast u32 4294967295 1 r` 6 us, `m.float.add f64 0x3fb999999999999a
0x3fc999999999999a r` 651 us and `m.int.powmod 4 13 497` 195 us; all stay inside their existing
budgets.

### Arithmetic in sh

The library now under `lib/deprecated/math` needed no syntax changes: its defaults already use `case`, `[ ]`, `data.array.*` and strip
leading zeros before arithmetic. `int64fix` now keeps its loop counters in `local`s instead of
leaking `__mf_n` / `__mf_i` / `__mf_e`. All 27 math modules run under `dash`; the slowest perf figures
are `math.median` 1238 us (budget 10000) and `math.sum` 434 us (budget 5000).

The library now under `lib/deprecated/data/float` had two real dash blockers: `${s:0:1}` / `${s: -9}` in `_bigint` and `10#$x`
arithmetic in `_bigint` and `_common`. Chunks are now cut with `${s%?????????}` plus a prefix
removal, leading zeros are stripped before a chunk reaches `$(( ))`, and `big_norm` drops all zeros
in one expansion instead of a per-character loop. All 14 modules run under `dash`; the one-shot zero
strip also made every shell faster, so the perf budgets were lowered (slowest `div` 23355 us, new
budget 100000; `tobytes` 18526 us, new budget 100000).

### Commands in sh

`lib/cmd` uses its extensionless defaults in dash: they already avoid `[[ ]]`, standalone `(( ))`,
arrays and other syntax dash cannot parse. The sh-specific fixes are in the shared code:

- `cmd.shlibs` checks for arguments with `[ $# -gt 0 ]`, because dash runs `(( $# ))` as a command.
  The loader recognizes a link named after any `cmd.*` (`ln -s shlibs wc`) by comparing it with the
  real script using `-ef`, so link dispatch works in dash too.
- `cmd.curl` and `cmd.wget` write to `-o`, `-D`, `-c` and `-O` destinations inside a subshell with
  stderr redirected first. A failed redirection then gives the documented status instead of ending
  the script (the same rule as `lib/net/http/requests/save.dash`).
- `curl` and `wget` run both HTTPS engines in sh: the shell TLS engine uses the portable crypto and
  the TCP FIFO handle, and `ext.tls` with an external client remains the other transport. Plain HTTP needs `nc`,
  `ncat` or `socat`.

All `cmd` tests run under `dash`, including the network and shell-TLS cases; the network tests skip
only when python3 or a TCP connector is absent.

### Crypto in sh

Crypto has four implementation styles:

- bash 4.3+: `.bash` files with namerefs, native arrays and generated comma expressions;
- zsh: `.zsh` files, often with `__crypto_zchunk` for long generated expressions;
- bash 3.2: extensionless defaults, full pure-shell ports using `eval` copies and native arrays
  where bash's POSIX mode allows them;
- dash: `.dash` variants using `data.array.*` proxies and generated `eval`'d assignment strings; AES-GCM runs
  on lists of byte values (`__crypto_aead_gcm_run`) with a 4-bit GHASH on 32-bit words (lib/crypto/DESIGN.md).

No crypto function shells out to openssl. Tests may use openssl to *make* certificates or reference
vectors; that is a test dependency, not a library one.

### Networking in sh

Most `lib/net` defaults were already POSIX: they use `data.array.*`, `data.map.*`, `case`, `[ ]` and
`$(( ))`, with socket fast paths isolated in `.bash` and `.zsh` files. Under dash:

- `net.tcp.open` returns a two-FIFO handle `RFD WFD HELPERPID PREFIX` from `.dash` instead of one
  descriptor: dash cannot make a bidirectional socket fd. `nc`, `ncat` or `socat` carries the bytes;
  `open.dash` prefers `ncat`/`socat` with `auto`, because GNU `nc` resets instead of half-closing.
- `net.tls` is a real shell TLS 1.3 engine in dash too: `session.dash`, `fetch.dash` and `available.dash`
  use the TCP handle and the portable crypto defaults; no openssl call is in the engine. A record is a list of byte values from the socket to the response file,
  never an array (lib/net/tls/DESIGN.md, "Records as lists"), which took the 40 KB exchange tests from over
  15 minutes to a few. `available.dash`
  says yes when a TCP connector is installed. Plain HTTP, https with `-T shell`, `net.http.requests` and
  `cmd.curl`/`cmd.wget --tls=shell` all work under sh; `ext.tls` with an external client remains the
  other https transport.
- `net.http.requests` uses `net.tcp.open`'s sh handle directly for `tcp` connections (`__net_tcp_sh_open_at`
  with the session's FIFO slot), and still uses its `nc`/`ncat`/`socat` helper for time limits.
  `__net_http_requests_fdready` returns 1 in dash (it cannot tell), so a dropped kept connection is retried
  for idempotent methods.
- `net.http.requests/_fd.sh` narrows descriptors to 3..9 and probes them in subshells; `save.dash` maps a
  failed output redirection to status 1 without ending the script. The sh net `.dash` files are those
  plus `net/tcp/{open,close,send,sendfile,sendbytes,recv,capture}.dash` and
  `net/tls/{session,fetch,available}.dash`; the other net modules use their extensionless defaults.
- All net unit tests now run under `dash`, including the shell TLS engine tests and the HTTP/requests
  shell-engine cases, even when the test files run in parallel. The remaining tests use the local
  python servers and openssl (test servers only). The `case $TEST_SHELL` performance budgets cover
  dash.

## ksh (ksh93)

ksh93 reads the same default files as dash, through `shlibs.source` (`lib/shlibs/source.ksh`), which
rewrites each file as it is read. Two ksh93 rules make that necessary (details and costs in
`lib/shlibs/DESIGN.md`, "ksh"):

- **No `local`, and `typeset` is static.** A `function NAME {` function has locals but cannot reach its
  caller's (an OUTVAR would miss them; `typeset -n` resolves only one call level up). A POSIX function sees
  its callers' variables as bash does but has no locals. shlibs keeps POSIX functions and emulates `local`:
  each `local` line saves the names it declares, and a function with one is wrapped so they are put back
  when it returns. Semantics are bash's dynamic scoping, except that a `local x` without a value keeps the
  outer value, as in dash. Only a `local` at the start of a line (or first in a one-line function) is
  rewritten.
- **A dot script is parsed whole**, so an alias an import makes at the top of a file is not seen by the
  functions below it. The rewrite runs the file one top-level command at a time.

So a module needs no ksh file of its own unless ksh can do the job better or needs other syntax. The
`.ksh` files so far:

- `shell/option/_option.ksh` (ksh's `set +o` format) and `shlibs/printf.ksh` (exact 64-bit integers, below).
- `io/fd/open.ksh`, `close.ksh`, `closefrom.ksh`: ksh93 takes only one digit in `N<`, so fds are opened
  with `exec {var}<`. Those fds are close-on-exec, and ksh keeps its own fds (the script, saved stdout
  and stderr) at 10 and above, so `io.fd.closefrom` closes only the fds `io.fd.open` registered
  (lib/io/fd/DESIGN.md).
- `ext/tool/sleep/*.ksh`: `sleep` is a ksh93 builtin, so the program is run by its path (`whence -p`).
  A background builtin `sleep` is a ksh subshell, whose pid is not the sleep's.
- `regex/match.ksh`, `str/regex.ksh`, `str/rematch.ksh`: `[[ =~ ]]` and `.sh.match`, no fork
  (lib/regex/DESIGN.md).
- `str/lt.ksh`, `str/upper.ksh`, `str/lower.ksh`: `[[ < ]]`, `typeset -u` and `typeset -l`.
- `time/now.ksh`, `time/format.ksh`: ksh's `printf %(...)T`, in a builtin command substitution (no fork).
- `sys/hostname.ksh`: caches `uname -n`.
- `data/array/*.ksh`, `data/map/*.ksh`, `str/words.ksh`: native indexed and associative arrays.
- `net/tcp/open.ksh`, `close.ksh`, `write.ksh`: ksh93's own `/dev/tcp`, as in bash; `write` forks its
  subshell, because `trap '' PIPE` hides the failed write there (lib/net/tcp/DESIGN.md).
- 64-bit integers ("Arithmetic in ksh93", below): `m/_nat.ksh`, `m/_dec.ksh`, `m/fix/*.ksh`,
  `m/float/*.ksh`, `data/bytes/_word.ksh`, `data/sequence/each.ksh` and `next.ksh`, `rand/random.ksh`,
  `crypto/_expr.ksh`, and in `crypto/hash` `_state.ksh`, `_stream.ksh` and the `_blocks.ksh` of each
  hash (the POSIX sh files, on 32-bit words; SHA-384 and SHA-512 on 32-bit halves).
- The pure-shell crypto and TLS: `crypto/util.ksh` (the POSIX crypto code on native arrays),
  `crypto/sig/_common.ksh` (narrower limbs), `crypto/kx/x25519.ksh` (17-bit limbs),
  `net/tls/session.ksh` and `available.ksh` (the POSIX client on ksh93's `/dev/tcp`). lib/crypto/DESIGN.md
  and lib/net/tls/DESIGN.md, "ksh".

`data.array.*` and `data.map.*` use ksh93's own arrays (`.ksh` files; lib/data/array/DESIGN.md and
lib/data/map/DESIGN.md, "ksh93"), and `data.array.local` and `data.map.local` are real locals there,
through the frames of the `local` emulation. A ksh script's own
`local` in a POSIX function is plain `typeset`: keep the code in a file read with `shlibs.source`, or use
`function NAME {` with `typeset`.

Portable code that ksh93 reads differently from the other shells; quote these, as the defaults now do:

- **Patterns.** A bare `|` or `&` in a `${x%pat}`-style pattern is ksh's alternation or AND, so
  `${x%%|*}` removes everything and a loop that splits on it never ends (`docopt.validation`'s enum
  message and `html.links` did that). Write `${x%%'|'*}`, `${x%%\&*}`. A bare `)` in a pattern does not
  parse.
- **fds.** `exec 12<file` is a command named `12`; a failed `exec` redirection ends the script (wrap
  it: `{ command exec ...; } 2>/dev/null`), and `exec ... 2>/dev/null` makes that redirection permanent.
- **Subshells.** `( ... )` and `$( ... )` are virtual: no fork, so closing an fd there can close the
  parent's until something forces a fork (`ulimit -t unlimited` does). `cd` to the directory ksh thinks
  it is already in does nothing, even if that directory was removed and made again.
- **Arithmetic** is floating point ("Arithmetic in ksh93", below); `read -t 0` reads.
- **Arrays.** `NAME=()` makes an empty compound variable, not an empty array (use `unset NAME; typeset -a
  NAME`), and in a function `NAME+=()` with an empty list leaves NAME no longer an array. `unset
  "NAME[$KEY]"` does nothing for a key holding `[`, `]` or `\`.
- **Statuses and builtins.** A job killed by signal N has the status 256+N, not 128+N. `kill` is slow
  (about 1.1 ms, even `kill -0`). ksh93 predefines aliases, among them `r` (`hist -s`), `type`, `hash`,
  `stop`, `history`, `integer` and `float`, which beat a function of the same name (the test framework
  removes `r`).

### Arithmetic in ksh93

ksh93 arithmetic is long double, a plain double on arm64: integers above 2^53 are rounded (`(1 << 62) +
1` loses the 1, `typeset -li` does not help), and a product beyond that does not wrap. The libraries
that need 64-bit integers keep every intermediate below 2^53 in their `.ksh` files: a 64-bit value is
decimal text worked with m._nat, or two 32-bit halves for its bits (`__m_fix_halves` and
`__m_fix_unhalves`, `lib/m/fix/_fix.ksh`), and a 32-bit word shifted left is cut first. m.fix's words
have bash's text (only -2^63 is the plain number), but ksh93 never reads one in arithmetic, and
`m.fix.expr` refuses 64-bit types. lib/m/DESIGN.md, "ksh93: 53-bit arithmetic", has the details.

ksh93u+ (arm64) also reports a division by any negative divisor as "divide by zero" (`$(( -8 / -9 ))`,
with a literal or a variable); `%` works. Divide by the magnitude, as m.int.div does:
`(b) < 0 ? -((a) / -(b)) : (a) / (b)` (the ternary is lazy in every shell).

The caller's name: ksh93 has no call stack (`${.sh.fun}` is the running function, nothing above it), so
`log.*` is an alias that reads the function's name where it is written, and `log.*` rules for one function
or library work as in bash and zsh (lib/log/DESIGN.md). Nothing else is known to be missing.

Bundles work: `shlibs export SOURCE ksh FILE` writes a ksh93 bundle. It carries `lib/shlibs/source.ksh`, and
the bundle runtime and every library file are text that `__shlibs_source_text` reads through the same
rewrite as a file (`local` emulated, one top-level command at a time), so nothing is written to disk.

## Cross-shell guarantees

These are the parts callers may rely on in every shell:

- **Output variables.** The last argument is an optional OUTVAR, as in `read` or `printf -v`.
  Without it the result is printed. Use OUTVAR on hot paths: `$(fn)` forks (about 750 us), an
  output variable costs a few microseconds. `shlibs.printf OUTVAR FORMAT ...` is the formatting
  form, not `v=$(printf ...)`.
- **Status codes.** 0 found/ok, 1 not found/invalid, 2 usage error. A missing key, empty array or
  out-of-range index assigns an empty string to OUTVAR.
- **Names.** Every function that takes a caller-supplied variable name validates it with
  `shlibs.isvarname ... || return 2` before any `eval`. zsh aborts on an invalid `typeset` name.
- **Arrays and maps.** `data.array.*` is indexed from 0 everywhere; `data.map.*` has the same
  key/value API in native and emulated forms. Generated code is also shell-neutral: `docopt.cmd`
  emits `data.array.fill` and `data.map.ismap`/`global`/`clear`/`set`, never `declare -A` or
  `name=(...)`, so `eval "$output"` works in all four shells.
- **Locale.** Byte-oriented code sets the C locale where it counts bytes or sorts in byte order.
- **UTF-8.** `lib/str` treats text as ASCII or UTF-8 in every shell. bash and zsh count characters in
  a UTF-8 locale; dash has no multibyte support (`${#s}`, `${s#?}`, `?` and `[...]` in patterns, and
  `[[:space:]]` all work on bytes or ASCII), so the str functions that count, cut or match
  characters have `.dash` files that do it themselves (lib/str/DESIGN.md, "UTF-8 in dash"). The
  remaining difference: a `[...]` range or class meant for non-ASCII characters matches bytes in dash.

## Known issues

These are open: recorded so they are not lost, not fixed.

### Child shells are started by name, not as the shell that is running

Some library code starts another shell to run a small script or to ask a question. It names that
shell (`sh`, `/bin/sh`, `bash`, `zsh`, `/bin/dash`) instead of running the interpreter of the current
script, so the child is whatever that name resolves to on the machine, in the caller's `PATH`. The
code assumes the child is a POSIX shell that behaves like the parent. Nothing checks that, and the
test suite cannot: a test running under one shell exercises the child only as whatever the name
happens to be on the test machine.

On macOS, `/bin/sh` is not a shell but a small launcher (a Mach-O binary) that runs the shell named by
the link `/private/var/select/sh`, `/bin/bash` (3.2) by default. So when the `sh` tests run
`/bin/dash`, every `sh -c` child below is bash 3.2 in POSIX mode: the dash target does not cover
them, and a bash-only construct in one of their scripts would pass every test here. On another
system `sh` may be dash, bash, busybox or something else, and a user's `PATH` can put any program
named `sh`, `bash` or `zsh` first. Each connection also pays for starting bash where dash would do.

| where | what it starts | for |
|---|---|---|
| `lib/net/tcp/open.dash` (`__net_tcp_sh_helper`) | `exec sh -c '...' shlibs-tcp-helper PREFIX PID CONNECTOR...` | the supervisor of every dash TCP connection: runs the connector (`nc`/`ncat`/`socat`) between the FIFOs, watches the parent, records the exit status; `net.tcp.close` sends it TERM |
| `lib/net/http/requests/_conn` (line 72) | `exec sh -c '...'` | net.http.requests' own connector helper |
| `lib/net/http/requests/_conn` (line 362) | `exec sh -c 'sleep ...'` | the timer for a request time limit |
| `lib/env/isexported` | `command /bin/sh -c '[ -n "${NAME+x}" ]'` | asks a child whether NAME is exported (bash 3, bash 4.3, sh) |
| `lib/shlibs/getfunc`, `lib/shlibs/hasfunc` | `bash --norc --noprofile -c`, `zsh -f -c` by `PATH` name | list the functions a file defines; the `bash` found first may not be the running bash (Homebrew bash 5 when the script runs under `/bin/bash` 3.2). The dash branch of `hasfunc` runs `${SHLIBS_SHELL_CMD:-/bin/dash}`, and nothing sets `SHLIBS_SHELL_CMD`. Both also put `$FILE` unquoted in the `-c` text |

Not decided: how to choose the child. The loader could record the running interpreter's path and
start helpers with it, so that a dash script really gets dash helpers (`$0` does not name the
interpreter of a sourced or `#!` script, so the path has to come from somewhere else); `command -p sh`
would at least ignore the user's `PATH`; or the helpers could be documented as POSIX scripts for the
system `sh` and tested under each `sh` on purpose. Whatever is chosen, the test suite should run these
children under the shell it claims to test.

### dash cannot name the caller

dash has no `FUNCNAME` and no call stack, so the portable default of `lib/log` (and the deprecated
`shlibs.log` that forwards to it) does not know which function or library called it. `log.debug` and
`shlibs.log` cannot name the caller, and the `SHLIBS_LOG` rules that apply to one function or one library (`lib=level`, `function=level`)
do not take effect in dash: only the global level does. Skipped under `dash`: `log._common
test_rules_per_logger`, `log.debug test_caller_name`, `test_function_rule_beats_library_rule`,
`test_library_rule`, `test_library_rule_covers_its_init` and `test_rule_can_silence_and_order_does_not_matter`.
Emulating a stack (each public function pushing its name) costs every call, so it is a plugin you turn on:
`shlibs.stack.enable` (lib/shlibs/DESIGN.md, "The emulated stack") before the imports, and `lib/log` then names the
caller in dash too, for wrapped library functions and the files the loader sources; a function a script defines has
no frame. Off, the above holds. The skips below stay: they run with it off (test/unit/log/stack.test.sh runs the
same rules with it on).

### `data.array.local` and `data.map.local` are global in dash

An emulated array or map is several variables (`NAME__a_n`, `NAME__a_0`, ...), which one `local` cannot
cover, so in dash `data.array.local NAME` creates or empties a global, and `data.map.local` does the
same in dash and bash 3.2. Functions that call each other share a working array of the same name: a
callee's `data.array.local T` empties its caller's `T`, and the array outlives the function. The rule
for library code is module-prefixed working names (`__str_wrap_*`, `__crypto_*`); nothing checks it.
Skipped under `dash`: `data.array.local test_does_not_touch_a_global_of_the_same_name`, and the same test
of `data.map.local` (bash 3.2 too).

### dash cannot see a `local` declared without a value

`local x` with no value leaves `x` unset as far as dash's expansions can tell (`${x+set}` is empty),
so a function cannot tell a bare local from an unset name. `data.map.ismap` therefore cannot refuse a
bare `local M` that was never made a map. Skipped under `dash`: `data.map.ismap
test_local_scalar_is_refused`.

### `rand.rand` repeats in command substitutions under dash

The emulated generator of the portable default keeps its state in shell variables, and every
subshell starts from the same copy, so every `$(rand.rand)` prints the same value (`6614 6614 6614`
here), while the output-variable form, `rand.rand v`, varies as it should. Reseeding from `/dev/urandom` when the
process changes would fix it at the cost of one `od` per subshell; dash has no `BASHPID`, so finding
out that the process changed is part of the work. Skipped under `dash`: `rand.rand
test_print_mode_values_vary`.

### `lib/str` patterns: ranges and classes match bytes in dash

`lib/str` treats text as UTF-8 in dash too (lib/str/DESIGN.md, "UTF-8 in dash"), and `?` and `[...]`
listing characters match whole characters. Still on bytes: a `[...]` range or character class meant
to match non-ASCII characters (`[à-ü]`, `[[:alpha:]]` for `é`), and any pattern that names more than
127 different non-ASCII characters. The Unicode white space dash recognises is the set bash and zsh use
on macOS. glibc's `[:space:]` leaves out the no-break spaces (U+00A0, U+2007 and U+202F), so `str.isspace`,
`str.trim`, `str.ltrim`, `str.rtrim` and `str.wrap` in bash and zsh count those three themselves: all
three shells agree on every platform.

### Pure-shell crypto and TLS are slow in dash

dash has no arrays and no comma operator, so the `.dash` crypto files keep their state in proxy
variables and run generated `eval` strings: one-block AES-GCM takes about 33 ms in dash against about
2 ms in bash and zsh, and the HTTPS tests of `cmd.curl` take about 10 minutes under `dash` (one reason a
full run leaves them out; AGENTS.md, "Testing"). Fine for an occasional handshake, not for bulk data.

### dash needs an external program for TCP

dash has no `/dev/tcp` and cannot open a bidirectional socket descriptor, so `lib/net/tcp` (and TLS,
HTTP and `net.http.requests` on top of it) needs `nc`, `ncat` or `socat` under `dash`. Without one, those tests
skip ("nc, ncat or socat is needed for dash sockets") and the functions report that no connector is
available.

### Bugs in every shell (expected failures)

Not dash issues, listed here so they are in one place; the tests mark them `xfail_on all`:
- `shlibs.import` returns 0 for a library that does not exist (`test_unknown_library_reports_failure`).
- `shlibs.install` copies `outer/inner` to `lib/inner` instead of `lib/outer/inner`
  (`test_dotted_names_map_to_directories`).
- `shlibs.register` used to be defined before `shlibs.hasmodule` was imported in `shlibs/__init__`, so
  the alias it uses did not exist yet. It is deprecated now and imported explicitly, after
  `shlibs.hasmodule`, so the old xfails are gone.

### The loader finds its library next to itself

`shlibs` sets `SHLIBS_SRC` (itself, absolute, links resolved) and `SHLIBS_LIB` (the `lib` beside it, unless the
caller already set one). bash and zsh know where a sourced file is; dash does not (its `$0` is the caller's),
so a dash script that sources `shlibs` must set `SHLIBS_SRC` first, as the test harness does, or `SHLIBS_LIB`.
Without either, `$HOME/Projects/shlibs` is used, silently. A child process gets `SHLIBS_SRC` exported, so it
can start shlibs with `. "$SHLIBS_SRC"` (lib/ext/tool/gnutls/_client does).

## Testing

`test/orphans.sh` lists the test servers and helpers an earlier run left behind, and `-k` (or
`test/run.sh -o`) stops them first; neither is automatic, since other runs may be testing at the same
time (see AGENTS.md, "Testing").

The harness runs `teardown` from an EXIT trap in each test's subshell. bash, bash 3.2 and dash run it
on `exit`, on a shell error and on a signal (dash only for a signal that is trapped, so the subshell
traps HUP, INT and TERM as exits). zsh leaves a subshell on an expansion error (`${x?word}`) without
running the trap or an `always` block, and a test cannot portably get a process group of its own in
a script (`set -m` works in bash, does nothing in dash and stops zsh), so background processes are registered with
`t_track` and stopped by the harness itself after each test. A shell also runs a trap only when its
foreground command ends, so when the harness is signalled it stops the test's children too.

`test/shells.conf` lists the four shells and their interpreters. `test/run.sh` runs all of them by
default; `-s "zsh bash"` overrides the list. Output arrives per shell at the end of that shell's
run. Some libraries take minutes (crypto, net.tls, net.http).

Every test file runs in all four shells, `shlibs.export` included (its tests build and run bundles:
about 6 s in bash 5, 16 s in bash 3.2, 23 s in dash and 37 s in zsh, in parallel with the other files).
A test that cannot apply to a shell says so with `skip_on` and a reason (`run.sh -x` lists them);
`test/run.sh -X SELECTOR` leaves a library, module or function out of a run.
`lib/token`, which had no tests, is retired to `lib/deprecated/token`.

Every module has a `test_perf` function. `assert_perf MAX_US N 'cmd'` measures best-of-three minus
the empty loop and fails above MAX_US. Budgets are about four times the measured cost (eight for
work that grows with input), rounded up and at least 50 us for a call that runs no process. A shell
with a slower implementation gets its own `case $TEST_SHELL` budget with a comment. `run.sh -p`
scales budgets for slow hardware; `-P` skips performance tests.

## Adding or changing a shell-specific file

1. Keep the public function name and API identical in every variant.
2. Put shell-only syntax in `NAME.bash`, `NAME.zsh` or `NAME.dash`; leave the default POSIX.
3. Import every module a file calls at the top of that file, before the functions that use the alias.
4. Update the library's `DESIGN.md` with the file table, decisions and measured timings.
5. Add or update the unit test and its `test_perf`, including a `dash` budget where needed.
6. Run `test/run.sh` for all shells in `test/shells.conf`, then `git diff --check`.

Do not commit unless asked.
