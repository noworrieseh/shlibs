# shlibs: notes for AI agents

A standard library of shell functions that hides the differences between shells,
so scripts can call `str.trim`, `data.map.get`, `fs.path.abspath` and the like without
caring which shell runs them. `GUIDE.md` is the guide to writing shlibs code (scripts and modules);
this file adds the rules for working on the repository. Performance matters: prefer constant-time code and
avoid forking a subshell on hot paths.

**All code under `lib/` follows `GUIDE.md`.** Read it before writing or changing a module. Where this
file is more specific (file naming, bash versions, settings, testing), follow both. In particular, use
the existing shlibs functions (`shell.retvar`, `is.varname`, `str.*`, `data.map.*` ...) rather than
re-implementing them in a module; add a missing function to its library instead of writing a private one.

## Supported shells

`SHLIBS_SHELL_INT` says which implementation files to load:

| `SHLIBS_SHELL_INT` | shells |
|---|---|
| `bash` | every bash, 3.2 to 5.x: the `.bash` files, each of which hands a bash too old for it the portable default (`shell.bashbefore`, below) |
| `zsh` | zsh 5.9 |
| `dash` | the POSIX target: `/bin/dash` in `test/shells.conf`, and bash started with `--posix` (which sets `SHLIBS_SHELL=bash` but the same `SHLIBS_SHELL_INT=dash`). Only the default files load (and any `name.dash`) |
| `ksh` | ksh93 (`/bin/ksh`, 93u+): the default files, read through `shlibs.source`, which emulates `local` and runs a file one top-level command at a time (lib/shlibs/DESIGN.md, "ksh"), and any `name.ksh` |

There is no separate bash 3 file type any more. bash 3.2 and 4.0 to 4.2 (no namerefs, no associative
arrays, no `${x,,}` before 4.0) still run in the test suite, as the `bash3` test shell (`/bin/bash` on
macOS), and every `.bash` file must work there or step aside for the default.

`SHLIBS_SHELL` is the shell's real name (`bash`, `zsh`, `dash`, `ksh`): it stays `bash` in bash's POSIX mode,
where `SHLIBS_SHELL_INT` is `dash`. The test framework labels its shells `bash`, `bash3` (bash 3.2), `zsh`,
`dash` and `ksh` (see `test/shells.conf`, where `dash` runs `/bin/dash` and `ksh` `/bin/ksh`). Every library is
ported to dash, and every test file runs in bash, bash3, zsh, sh and ksh; a test that cannot apply
to a shell says so with `skip_on` (ksh's reasons: SHELLS.md, "ksh"), and a shell that cannot run a whole library
is named in the `skip=` list of `test/shells.conf` (ksh's is empty).

**File naming rule.** A function's implementation is a file in `lib/<library>/`. The file with no
extension is the default and must work in every shell, including POSIX sh (no arrays, `[[ ]]`,
`printf -v`, `${!x}`). `local` is the one exception: it is not POSIX, but bash, zsh, dash and busybox sh
have it and the loader already needs it, so a default may keep its working values in `local`s rather
than in globals (ksh93 lacks it: there the loader rewrites each line that starts with `local`, so keep a
`local` at the start of its line, or first in a one-line function; lib/shlibs/DESIGN.md, "ksh"). A shell-specific version, used only when it is faster or needs
different syntax, is `name.<SHLIBS_SHELL_INT>` (`name.bash`, `name.zsh`). If an implementation works
everywhere except zsh there are two files, `name` and `name.zsh`. A variant that would only repeat another
one starts from it (`name.zsh` contains `shlibs.base bash`; a variant that only changes some functions of the
default starts with `shlibs.base`) instead of copying it. A file never sources another by a path: variants use
`shlibs.base`, other code `shlibs.import`, and `shlibs.text`, `shlibs.path` and `shlibs.exists` answer what a
file needs to know about the library (test/unit/shlibs/sourcing.test.sh enforces it). Use
extension files, not per-shell subdirectories, and keep every variant defining the same function name
(`__lib_func`) and behaving the same.

**bash versions.** A `.bash` file is loaded by every bash, so it must say what it needs. How depends
on the difference:

| difference | where it goes |
|---|---|
| the file's whole approach needs a newer bash (associative arrays, namerefs: lib/data/map, the crypto libraries) | a guard at its top hands an older bash the portable default: `if shell.bashbefore 4 3; then return 1; fi` (`shlibs.import` loads the default when the shell's file returns 1) |
| one feature varies by version, same approach (`${x@a}` from 5.0, `exec {fd}<>` from 4.1, bash 3.2's `printf 'c` bug) | an `if shell.bashbefore ...; then ... else ... fi` in the file that defines the function one way or the other (`map/ismap.bash`, `net/tcp/open.bash`, `shlibs/printf.bash`) |

Both run once, when the file is sourced, never per call. A zsh file that starts from a `.bash` file (`shlibs.base bash`) passes
through the guard (`shell.bashbefore` is false outside bash). Files written before this rule use 4.3
(the old bash 3 boundary) in their guard; lower it where the code needs less.

The `dash` target runs the defaults, but in bash: bash's POSIX mode still accepts `local`, `[[ ]]` and
arrays, so it shows that a default behaves correctly, not that it is strictly POSIX: dash (the `dash` test
shell) and ksh93 are what check that. ksh93 also cannot parse a bare `)` in a pattern (`${x%) *}`: quote
it, `${x%') '*}`) or zsh-only syntax anywhere in a file it reads (put such code in a `.zsh` file, or in an
`eval` string in the loader). Under `dash`, bash's POSIX mode also turns off process substitution (`<(...)`): read a command's
output from a here-document instead. Do not add syntax that only one shell accepts outside a per-shell
file.

## Layout

```
shlibs              loader; sets SHLIBS_SHELL, SHLIBS_SHELL_INT, SHLIBS_SRC (exported), SHLIBS_LIB
curl wget           symbolic links to shlibs: run under those names it is cmd.curl / cmd.wget
                    (`./curl --tls shell URL` is the shell TLS engine end to end)
bash.init zsh.init  per-shell setup
lib/<library>/      one directory per library (cmd, crypto, data, docopt, env, fs, html, io, json, log, net, proc, rand,
                     regex, shlibs, str, sys, time, validate, var, version; net has ip, tcp, tls, http and requests; crypto has hash, aead,
                    cipher, kx, sig, asn1 and x509 subdirectories), each with a DESIGN.md (see "Module design docs")
test/               test framework, unit tests (test/unit), benchmarks (test/bench) and test fixtures
                    (test/support: TCP and HTTP servers, certificates, TLS server); see Testing
test-*.sh           older hand-run scripts (test-main.sh is shared by test-<shell>.sh)
old/ bak*.tar ttt/ zzz/   scratch and backups: ignore
```

The tree is a git repository, and the owner commits to it (and edits, moves and renames files)
while you work: `git status --short` and `git diff --stat` show what is uncommitted, and a file with no
diff is the committed version. Do not commit unless asked. Files change under you: re-read a file
before editing it (compare it with the copy you started from; a whole library can have moved, as
lib/x509 did to lib/crypto/x509), and never overwrite work in progress.

## Module design docs

Each library describes itself in `lib/<library>/DESIGN.md`: its functions, the files and which shells use
them, the data representation, decisions, gotchas, known bugs and tests. Read the one for the library you
change, and update it in the same change. This file only holds what applies to every library.

| library | what | design |
|---|---|---|
| data.array | indexed arrays, used only through `data.array.*` | `lib/data/array/DESIGN.md` |
| data.map | associative arrays (key/value) | `lib/data/map/DESIGN.md` |
| str | string functions | `lib/str/DESIGN.md` |
| time | date and time (`time.stamp FORMAT`: now, with `%f`, no process) | `lib/time/DESIGN.md` |
| file, path | file operations for scripts (read, write, copy out, temporary files, atomic changes, locks, cleanup, listing), path strings | `lib/fs/file/DESIGN.md`, `lib/fs/path/DESIGN.md` |
| proc | the script's own processes: `proc.start HANDLEVAR CMD...`, `proc.wait [-t SECONDS] HANDLE [STATUSVAR]` (-t: 1 when the time ran out, the process left running), `proc.alive` (a zombie is not), `proc.stop [-t] [-k S] HANDLE...` (TERM, KILL after the grace, waits), `proc.gone HANDLE [S]` and `proc.until [-t S] CMD...` (the polls, for what no process announces), latches (`proc.latch.hold`, `release`, `wait`, `drop`: one process waits for another on a FIFO, no delay), and counting semaphores (`proc.sem.new`, `wait`, `post`, `run`, `reclaim`, `drop`; a mutex is a semaphore of one; holders are recorded, so a dead holder's token comes back), time limits (`proc.watchdog.start`, `stop`, `wait`, moved from net.tcp.watchdog; `proc.limit SECONDS CMD...`: its status or 124), a command's output as a descriptor (`proc.popen FDVAR HANDLEVAR CMD...`, for sh, which has no process substitution); the tool questions (state, children) go through `ext.proc` | `lib/proc/DESIGN.md` |
| io | how bytes move: descriptors the shell picks (`io.fd.open VAR r\|w FILE`, `close`, `ready`: would a read block), reads that never read ahead (`io.fd.read`, `io.fd.copy`), a copy to the end (`io.fd.copyall`) and the chunk loop `io.each` | `lib/io/DESIGN.md`, `lib/io/fd/DESIGN.md` |
| pathlist | colon-separated directory lists in a variable (`PATH`, `MANPATH`) | `lib/fs/pathlist/DESIGN.md` |
| docopt | docopt argument parsing and the `cmd` command | `lib/docopt/DESIGN.md` |
| shlibs | loader, import, `compat` and other core functions; `shlibs.export` (`shlibs export SOURCE SHELL FILE`): a module or script with every file it needs in one standalone script, loaded by lib/shlibs/_bundle; SHELL is bash, zsh, dash or ksh (a ksh bundle also carries lib/shlibs/source.ksh and reads every file through `__shlibs_source_text`) | `lib/shlibs/DESIGN.md` |
| setting | module defaults a script can change once instead of on every call: `setting.define` (module side), `setting.get`, `setting.set`, `setting.reset`, `setting.lib` (a script's side); the value is the plain variable `SHLIBS_CFG_<KEY>` | `lib/shlibs/DESIGN.md` (Settings) |
| shlibs.pwd, shlibs.realpath (deprecated) | the earlier subshell-based path helpers, kept under `lib/deprecated/shlibs`; `shlibs.import shlibs` no longer imports them; use `fs.path.pwd` and `fs.path.realpath` in new code | `lib/deprecated/DESIGN.md` |
| shlibs.setting, settings, get, set, reset (deprecated) | the earlier names of the `setting.*` functions, kept under `lib/deprecated/shlibs` with a registry of their own; `shlibs.import shlibs` no longer imports them; use `setting` in new code | `lib/deprecated/DESIGN.md` |
| log | leveled messages (`log.error` `warn` `info` `debug` `trace`; the old `shlibs.log` is deprecated and forwards to `log.debug`) to loggers, each an instance of a registered type (`log.console`, `log.file`, `log.fd`; `log.register LABEL FUNCTION` adds more), all configured by `SHLIBS_LOG`: per-logger levels and `library=level` / `function=level` rules, `@NAME=LABEL[:ARG]` sections (`SHLIBS_LOG="warn net.tls=debug @t=file:/tmp/t.log trace"`); timestamps by the `log.timestamp` setting (default `$SHLIBS_LOG_TIMESTAMP`, a `time.stamp` format; empty: none); `log.loggers`, `target`, `config`, `add`, `remove`, `configure`, `types` read and change it | `lib/log/DESIGN.md` |
| env, sys | environment variables, .env files, shell, session and user; which machine | `lib/env/DESIGN.md`, `lib/sys/DESIGN.md` |
| shell | facts about the shell, and shell behaviour a function changes and puts back: `shell.name` / `shell.version` / `shell.isbash` / `shell.isbash3` / `shell.iszsh` / `shell.isinteractive` / `shell.islogin`, `shell.parent` (the shell that started this process), `shell.option.enable` / `disable` OPT..., `shell.option.names` (the options this shell has), `shell.option.state` (their states), `shell.option.done` | `lib/shell/DESIGN.md`, `lib/shell/option/DESIGN.md` |
| rand | pseudo-random numbers (`rand.rand`, `rand.random`) | `lib/rand/DESIGN.md` |
| data.bytes | byte arrays (`data.array.*` arrays of 0-255): hex, Base64, files, pack/unpack | `lib/data/bytes/DESIGN.md` |
| data.float (deprecated) | floating numbers as decimal text: exact arithmetic and IEEE-754 binary32/64 bits and bytes (`data.float.add`, `div`, `round`, `tobits`, `frombits`, `tobytes`, `frombytes`); kept under `lib/deprecated`, with the old names working through the loader fallback; use `m` in new code | `lib/deprecated/data/float/DESIGN.md` |
| cmd | pure shell versions of standard commands with the commands' own options (`cmd.cat`, `cmd.wc`, `cmd.head`, `cmd.tail`, `cmd.grep`, `cmd.touch`, `cmd.mktemp`, `cmd.which`, `cmd.curl`, `cmd.wget`; `cmd.stat`, `cmd.bsdstat`, `cmd.gnustat` translate stat syntaxes; `cmd.shlibs`: the `shlibs` tool). Not wrappers: an unsupported option gives status 2, a binary runs only where POSIX sh is the sole limitation; `--var VAR` first stores the output; internal helpers in `cmd._helpers`. No library calls them (test/unit/cmd/no_library_callers.test.sh) | `lib/cmd/DESIGN.md` |
| regex | POSIX ERE matching in every shell (`regex.match`, `regex.escape`, `regex.frombre`): `[[ =~ ]]` in bash and zsh, awk in sh for now | `lib/regex/DESIGN.md` |
| version | version numbers: validate (`version.isvalid`, `version.issemver`), compare (`version.compare`, `version.atleast`, `eq` `lt` `ge` ...), npm-style ranges (`version.satisfies`), parts, `normalize`, `bump`, `sort`, `max`, and `version.extract` from `--version` text | `lib/version/DESIGN.md` |
| net.tcp | TCP connections and TCP/TLS exchanges (`/dev/tcp`, `ztcp`, `nc`; sh uses a two-FIFO handle from `nc`/`ncat`/`socat`; `net.tls.ext`: `ext.tls` and an external TLS client) | `lib/net/tcp/DESIGN.md` |
| net.http | HTTP, the parts both clients share: `net.http.url` (parse, parts, resolve, pairs), `net.http.header`, `net.http.message` (read a response, write a request head), `net.http.cookie` (jar, RFC 6265, Netscape files), `net.http.redirect`, `net.http.proxy`, `net.http.date`, `net.http.robots`, `net.http.crawl` (wget `-r` with a fetcher function); the two clients below | `lib/net/http/DESIGN.md` |
| net.http.client (deprecated) | curl-style HTTP/1.1 client: `net.http.client.fetch`, redirects, cookies, proxies; `net.http.client.crawl` (wget `-r`); kept under `lib/deprecated`, with the old names working through the loader fallback; `shlibs.import net.http` no longer imports it; use net.http.requests in new code | `lib/deprecated/net/http/client/DESIGN.md` |
| net.http.requests | requests-shaped HTTP/1.1 client: a response map with a body file, kept-alive sessions, redirects, cookies, proxies and forms/JSON; helpers over FIFOs where the shell has no sockets | `lib/net/http/requests/DESIGN.md` |
| html | what a crawler needs from HTML: `html.links` | `lib/html/DESIGN.md` |
| crypto, net.tls | pure bash (4.3+) and pure zsh SHA-2, HMAC, HKDF, AES-GCM, X25519 (`crypto.hash`, `crypto.aead`, `crypto.cipher`, `crypto.kx`), signature checks (`crypto.sig`: ECDSA P-256/P-384, RSA PKCS#1 v1.5 and PSS), DER reading (`crypto.asn1`), certificates (`crypto.x509`: verify, verify_chain, parse, pem_read, hostmatch); zsh adapts the sig, asn1 and x509 bash files at load (crypto/util.zsh), TLS 1.3 (`net.tls`: bash, 3.2 included, zsh, dash/sh and ksh; bash before 4.3 runs the crypto defaults); all `crypto` defaults are full portable pure-shell ports with no openssl calls | `lib/crypto/DESIGN.md`, `lib/crypto/sig/DESIGN.md`, `lib/crypto/asn1/DESIGN.md`, `lib/crypto/x509/DESIGN.md`, `lib/net/tls/DESIGN.md` |
| net.ip | IP addresses as data: `net.ip.tohex` (the canonical bytes of an IPv4 or IPv6 address, as hex) | `lib/net/ip/DESIGN.md` |
| data.list | Lisp-style lists on top of `array.*` (`data.list.car`, `data.list.cdr`; `lisp.*` removed) | `lib/data/list/DESIGN.md` |
| data.sequence | integer sequences (start, end, step) held as three numbers and walked as generators, never built: `data.sequence.new`, `iter` / `next` / `iterfree` (a cursor), `each`; up to 18 digits, up or down | `lib/data/sequence/DESIGN.md` |
| math (deprecated) | integer and decimal arithmetic without processes: `math.round`, `floor`, `ceil`, `trunc`, `abs`, `sign`, `isint`, `modulo`, `clamp`, `clamp01`, `inrange`, `lerp`, `percent`, `sum`, `average`, `median`, `min`, `max`, `gcd`, `lcm`, `pow`, `sqrt`; fixed-point helpers in `lib/deprecated/math/_common`; kept under `lib/deprecated`, with the old names working through the loader fallback; use `m` in new code | `lib/deprecated/math/DESIGN.md` |
| m | one math library, pure shell: exact decimals (`m.add`, `div` to `m.digits` significant digits, `round`, `quantize`, `pow`, `sqrt` ...), integers of any size (`m.int.div`, `mod`, `gcd`, `powmod`, `isqrt`), fixed-width i8..u64 with checked, `_wrap` and `_sat` arithmetic, bit operations and 64-bit shell words (`m.fix.add_wrap i8 127 1`, `m.fix.toword u64 ...`), unchecked word `_fast` variants and `m.fix.expr` (the formulas as arithmetic text, for crypto-style inline `$(( ))`), IEEE 754 f16/bf16/f32/f64 (`m.float.add f64 0.1 0.2`, `tobits`, shortest `todec`); typed names from `lib/m/__aliases__` (`m.i32.add`, `m.u64.rotl_fast`, `m.f64.sqrt`), made only when imported; kernels in `lib/m/_nat` and `_dec`; independent of the deprecated `lib/deprecated/math` and `lib/deprecated/data/float` | `lib/m/DESIGN.md` |
| is | portable predicates for text values: IP addresses and CIDRs, netmasks, MAC/EUI-64, DNS names, email, URI/URL, UUID, ports, numbers, hex, Base64/Base64url, booleans, Luhn and credit cards; status-only, no processes, helpers in `lib/is/_common` | `lib/is/DESIGN.md` |
| json | JSON documents: `json.parse` / `json.read` text into a named document, `json.get` `set` `delete` `has` `type` `keys` `length` by a jq-like path (`.a[0]["b.c"]`, `[-1]`, `[]` to append), `json.get` always gives a json var (a reference to the slot, sharing the storage), `json.value` a scalar's text, `json.copy` a deep copy, `json.dump` / `json.write` compact or pretty (`-p`, `-i N`, `--tab`), `json.new`, `json.free`, `json.isdoc` (status 0 for a document or valid reference; `net.http.requests -j` uses it), `json.lasterror` (failures are logged with `log.error`; this gives the last message); containers kept by `lib/json/_store` (one `data.map`/`data.array` per container, in zsh one map per document) | `lib/json/DESIGN.md` |

Portable code uses `array.*` for indexed arrays and `data.map.*` for associative arrays, never the shell's own
syntax, so it runs in every shell. A new library gets a `DESIGN.md` too.

**All arrays in `lib` use `data.array.*`** (declaration, indexing, slicing, copying) in every shell
variant, not just the portable ones. Native arrays are allowed only where there is a performance
justification: measure the difference, keep the native form in a per-shell file, and record the timing
and the reason in that library's `DESIGN.md`. Without such a record, use `data.array.*`.

## How loading works

```sh
. ./shlibs
shlibs.import array path str.trim     # a whole library, or one module
```

- `shlibs.import lib.func` finds the implementation, sources it, and creates the
  alias `lib.func` that points at the function `__lib_func`.
- File choice for `lib/<lib>/<func>`: `func.<SHLIBS_SHELL_INT>` (for example `head.bash`, `head.zsh`) if it
  exists, otherwise the plain `func` (the portable default).
- A library directory has an `__init__` that imports its modules. A module file may
  set `SHLIBS_ALIAS` to name a different function.
- A name with no file may be a row of its library's table, `lib/<lib>/__aliases__` (lib/m has one):
  `NAME NEEDS TARGET`, with placeholders such as `m.{T}.add`. Importing the name makes only that
  alias, and importing a prefix (`m.i32`) makes the names under it. `shlibs.aliases LIB [PREFIX]` in an
  `__init__` makes the library's share. `shlibs export` bundles the table and what the rows need.
  Details: lib/shlibs/DESIGN.md, "Names from a table".
- Plugins (`shlibs.plugin.create NAME HANDLER [SHELLS]`, and `.read`, `.update`, `.delete`, `.list`) run a handler before
  and after library calls. While one is enabled, `shlibs.import` makes the alias `str.upper` as
  `__shlibs_api_call __str_upper` (lib/shlibs/import) instead of `__str_upper`; create plugins before the imports they
  should see. Details: lib/shlibs/DESIGN.md, "Plugins".
- dash has no call stack: `shlibs.stack.enable` (before the imports) keeps one as a plugin, and `lib/log` names its
  caller from it (`lib/log/_common.dash`). Only wrapped library functions, the loader's functions and the files it
  sources have a frame. `shlibs.profile.enable` times library functions the same way (lib/shlibs/DESIGN.md).
- `shlibs.trace.enable [NAME...]` writes a line for each call of the tracked library functions, and for its return (its
  own output: stderr or `shlibs.trace.output PATH`, not lib/log). Like the other plugins, enable it before the imports.
- **Imports go at the top of a script.** Public names are aliases, and an alias only
  exists for code parsed after the import. A library that calls another module's
  alias inside a function must import that module first (this was the cause of the
  fs.path.basename bug and the old, now deprecated shlibs.register bug).
- `SHLIBS_LIB` is the `lib` directory next to the `shlibs` script (or the `SHLIBS_LIB` the caller set), so a
  copy of the tree (a worktree, a checkout in `/tmp`, a container) runs its own library. bash and zsh find the
  script themselves; dash cannot tell where a sourced file is, so a dash script that sources `shlibs` sets
  `SHLIBS_SRC` first (the test harness does), and a child process has it from its parent (the loader exports
  it). With neither, sourcing fails with "shlibs: no library at ...": there is no fixed fallback path. An
  installed copy (install.sh) has its directory written into it (`__shlibs_home`) and needs none of this.
  Loading only reads `SHLIBS_LIB`. A single implementation file can also be
  exercised without the loader:

  ```sh
  shell.bashbefore() { return 1; }; shlibs.import() { :; }       # stand-ins for the loader
  . lib/crypto/hash/sha256/_blocks                                # the SHA-256 block routine alone
  _H=(0x6a09e667 0xbb67ae85 0x3c6ef372 0xa54ff53a 0x510e527f 0x9b05688c 0x1f83d9ab 0x5be0cd19)
  _m=(97 98 99 128 0 0 ...)                                       # one padded 64-byte block
  __crypto_hash_sha256_blocks                                     # _H: the words of the digest
  ```

  That is enough to time a function or compare it with a reference; the real check is still
  `test/run.sh` in the real tree.

## Writing library functions

- **Return values:** the last argument is an optional output variable, as with
  `read`/`printf -v`: `data.map.get NAME KEY outvar`, `fs.path.abspath P outvar`. Without it,
  print the value. Use the output variable on hot paths: `$(fn)` forks a subshell
  (about 750 us) while an output variable costs a few microseconds. To format text into a
  variable, use `shlibs.printf OUTVAR FORMAT ARG...`, never `v=$(printf ...)`: it is `printf -v` in
  bash and zsh and a fork-free printf in sh (see lib/shlibs/DESIGN.md).
- **Call other modules by their public names** (`data.map.get`, `str.trim`, `shell.retvar`), never by
  their functions (`__data_map_get`), and import each module a file calls at the top of that file: an
  alias expands only in code read after it exists, so the import must come before the functions
  that use it. Call a `__lib_func` directly only where there is no alias to use: internal helpers
  that have no public name (`__version_split`, `__data_map_find`), a function of the same module (its
  alias is made only after its file is read; a per-shell file that sources the default counts as
  the same module), the shlibs bootstrap in lib/shlibs, a module imported lazily inside a function
  body (its alias is made after the function was read: `net.http.client.fetch` imports `net.tls.fetch` only for
  the shell engine and calls `__net_tls_fetch`), and places that need a function's name rather than a call
  (`SHLIBS_ALIAS=__data_map_global`, `command -v __net_tls_fetch`).
- Validate output-variable names before assigning (letters, digits, underscore, not
  starting with a digit) and return 2 on a bad one: `is.varname NAME || return 2` (several
  names in one call: `is.varname "$1" "$3" || return 2`), or
  `[ -z "$OUTVAR" ] || is.varname "$OUTVAR" || return 2` for an optional OUTVAR. Do
  not write the `case` check inline. In zsh an invalid `typeset` name aborts the whole script.
- Do not leak globals, and do not pass data between functions through global state: keep working
  values in `local`s and return results through the exit status and caller-named output variables
  (lib/version is written this way). Prefix locals in functions that take caller-supplied variable
  names (`__data_map_ref`, not `_arr`), so a caller's variable cannot collide with them.
- Library code outside the per-shell files (`*.bash`, `*.zsh`) must not test
  for a shell or use shell-only syntax. Put the difference in shlibs: a per-shell file
  variant, or `shell.compat` for code written in bash style. Functions that `shell.compat`
  code calls (`data.map.*`, `array.*`, `str.*`) must work under its zsh options too: use
  `setopt localoptions noksharrays` in zsh implementations that expand arrays.
- Never `eval` caller-supplied text (keys, values). Pass data through variables.
- Missing key, empty array, index out of range: assign an empty string to the output variable.
  Return status: 0 found, 1 not found, 2 usage error.
- **Defaults a script may want to change** (a result variable's name, a mode) are settings, not
  ad-hoc globals: declare them in the module file with `setting.define LIB.NAME DEFAULT 'description'`
  (in every file of the library that reads it; a second declaration is a no-op), read them with a plain
  `${SHLIBS_CFG_LIB_NAME:-DEFAULT}` (no function call), check the value where it is used, and let an
  explicit option on the call win. Scripts use `setting.set` / `setting.get` / `setting.reset` /
  `setting.lib`, or `local SHLIBS_CFG_...` for one function. See "Settings" in lib/shlibs/DESIGN.md.

### Cross-shell gotchas found in this codebase

- zsh `typeset -g "name[$key]=value"` evaluates `$` and `$(...)` inside the key, and
  `a["$k"]=v` stores the quotes as part of the key. Use `eval "name[\$k]=\$v"` (validated name).
- bash `unset "ref[$k]"` expands the key a second time (running `$(...)` in it and missing keys
  with quotes or `]`); write `unset 'ref[$k]'` so unset expands it once.
- zsh does not word-split unquoted scalars. `for x in $str` works in bash, not zsh.
- zsh: `[[ $x ]]` is a syntax error (use `-n`); `${s:i:1}` with a variable named
  like a modifier (`i`, `s`, `e`...) fails (use `${s:$i:1}`); `07777` is decimal
  (use `8#7777`); locals named like special parameters (`aliases`, `status`, `path`)
  break; arrays are 1-based unless `ksh_arrays` is set.
- bash: `${x,,}` and `${x^^}` need 4.0, `printf '%(fmt)T'` 4.2, `declare -g` 4.2,
  namerefs (`local -n`) 4.3. `shopt -q` returns 1 for both an off option and an
  unknown one; `shopt -s` fails only for an unknown one.
- bash 3.2 has no associative arrays and no namerefs; `lib/data/map` emulates them (see its DESIGN.md).
- dash arithmetic has no comma operator and does not evaluate an expression held in a variable
  (`$((1,2))` is a syntax error; `x='a=1,b=2,3'; $((x))` fails). Where bash and zsh use one comma
  expression as a subroutine, a `.dash` file must generate semicolon-separated assignments and run
  them with `eval`, split into chunks if needed (lib/crypto/hash/sha256/_blocks.dash). A pasted
  `-9223372036854775808` is clamped to `-9223372036854775807`; compute it as
  `-9223372036854775807 - 1` and keep the resulting word in a variable (lib/m/fix/_fix.dash).
- dash also ends the script on a redirection error in a compound command used as a condition, and its
  `exec` accepts only descriptors 0 to 9 before `<` or `>`. Probe descriptors in a subshell, keep
  dash-specific descriptor choices in a `.dash` file (`lib/net/http/requests/_fd.sh`), and redirect stderr
  before a redirection that may fail (`lib/net/http/requests/save.dash`, `lib/cmd/curl`, `lib/cmd/wget`).
  Standalone `(( ))` is not an arithmetic command in dash either: use `[ $# -gt 0 ]`, not `(( $# ))`
  (`lib/cmd/shlibs`).
- zsh arithmetic, found porting lib/crypto (details in lib/crypto/DESIGN.md, "zsh"): its default operator
  precedence is not C's (`<<` `>>` `&` `^` `|` bind tighter than `*` and `+`: `i * 7 & 255` is
  `i * (7 & 255)`; `setopt localoptions cprecedences` in a .zsh file); a bare expression variable that
  is not the last operand of a comma is evaluated after the rest of the command (`((A, B))` runs B
  first: write `((0+A, B))`); one expression holds only about 100 operands of a comma list ("stack
  overflow"; nest expression variables, `__crypto_zchunk`); and a literal or array element of 2^63 or
  more in size is "number truncated" (bash wraps it), so `-2^63` cannot be stored in an array and read back. For constants and values converted once, use
  `m.fix.toword`, `m.fix.fromword` and `m.fix.wordfix` (lib/m/DESIGN.md) instead of a new workaround.
- More zsh differences, found porting lib/net/tls and lib/crypto/x509 (rules in `crypto/util.zsh`, `__crypto_zport`):
  an assignment in the middle of `?:` needs parentheses (`c ? (x = 1) : 1`); `${x//#/y}` anchors
  instead of replacing `#` (write `\#`); printf `%b` reads octal escapes only as `\0NNN`; under
  `ksh_arrays` `$name` of an associative array is one value (use `${(k)name[@]}`), and the subscript
  flag `(ib:N:)` counts its start N from 1 while its result counts from 0; `(I)` returns 0 both for
  "no match" and for index 0 there; `local x` twice in one function prints x without
  `typeset_silent`; `status` cannot be a local. And quotes do not protect `/` in the pattern of
  `${x//pat/rep}`: put a pattern with `/` in a variable.
- zsh `set -A name --foo bar` drops a first word that starts with `-` when `ksh_arrays` is on;
  assign with `name=(...)` instead.
- Unquoted `$@` in a generated function (see the deprecated `lib/deprecated/shlibs/map`) splits arguments.
- zsh slows *every* function call with the number of variables in the shell (an empty function: 8
  us with a few hundred, 34 us with 10000 arrays; each `data.*` call from 36 to 154 us). A design
  with one global per item (a map or array per record) slows the whole script; lib/json keeps a
  document in one map in zsh for this (`lib/json/_store.zsh`).
- dash slows every variable access with the number of variables in the shell, and an emulated array element is
  a variable: a `data.array.get` is 33 us with a few variables and 100 us with 16,384 (an AES block: 1.4 ms and
  16 ms). Large data, such as a TLS record, stays a string or a list of words (lib/net/tls/DESIGN.md, "Records
  as lists").
- bash 3.2: an unquoted assignment `v=${a[@]:i:1}` turns a newline in the element into a space;
  read one element as `${a[i]}` (lib/data/array/remove_at.bash).
- bash 3.2 copies a caller's positional parameters at every function call: a loop that calls
  functions while `"$@"` holds thousands of words is quadratic (lib/str/split moves them into an
  array first).
- bash 3.2: every expansion that searches a long string is quadratic, whether `${s#*pat}`,
  `${s%%pat*}` or removing a literal prefix `${s#"$p"}` (500 keys in one table: 18, 1 and 21 ms;
  3000 keys: 722, 24 and 856 ms; the C locale does not help); only `case $s in *pat*)` stays
  cheap. Keep strings that are searched short (lib/data/map/DESIGN.md, "Why buckets").
- zsh: in an eval'd assignment `name[$i + 1]=v` the space makes the subscript a pattern ("bad
  pattern"); compute the index first (`name[$((i + 1))]=v`).
- zsh does not split an unquoted `$var`, so field splitting (`IFS=,; set -- $s`) needs a `.zsh`
  file there (`${(@ps:,:)s}`, lib/str/split.zsh).
- Background jobs, found building lib/proc (details in lib/proc/DESIGN.md): bash 3.2 execs a `command X`
  inside a function or `{ }` group run with `&`, so the job ends with that program (every ext tool runs its
  program with `command`): start a function in the background as `( f ) &`, or with `proc.start`, never `f &`.
  A background command's stdin is /dev/null before its redirections, so `<&0` does not pass stdin in dash and
  ksh93 (copy it to a free descriptor first, as proc.sem.run does). Inside a `{ ... & } 9<&0` group ksh93 gives
  the job's status as 0 or 127 and zsh may lose the job ("not a child of this shell"). A `wait` cut short by a
  trapped signal returns 128+N, but 1 in ksh93: test `kill -0` afterwards instead of the status. ksh93 says 0
  for a `( )` subshell whose redirection failed: probe a descriptor with a simple command
  (`true 2>/dev/null <&N`), not `( : <&N )`. In dash and bash 3.2 a trapped signal that comes in the instant
  a `read` starts is not seen until the read returns (about once in 300): whoever must end such a wait for
  certain also writes what it waits for (releases the latch), or signals again.

## Testing

```sh
test/run.sh                 # every test, every shell in test/shells.conf
test/run.sh map             # one library
test/run.sh data.map.get         # one function
test/run.sh -s "zsh bash"   # choose shells (options may go before or after the selectors)
test/run.sh -X shlibs.export -X cmd   # leave out what a selector matches (repeatable; same forms as selectors)
test/run.sh -D math         # also run the tests of deprecated libraries (lib/deprecated); left out without -D
test/run.sh -v              # list each test with measured performance;  -x  list expected failures and skips
test/run.sh -p 4            # multiply every performance budget by 4 (slow machine); -p 0 skips them
test/run.sh -P              # do not run the performance tests at all (reported as skipped)
test/run.sh -L 3            # the host is busy above a 1-minute load of 3 (default: half the CPUs; -L off: never)
test/run.sh -j 1            # one test file at a time (default: one per CPU; a perf test that fails in parallel is rerun alone)
test/run.sh -T 300          # a job (one test file in one shell) over 300 s is stopped and fails (default 900; -T 0: no limit)
test/run.sh -b map          # benchmark lib/data/map against native associative arrays (test/bench)
test/orphans.sh [-k]        # list (-k: stop) test processes an earlier run left behind
test/orphans.sh -a [-k]     # every test process, running runs included (any shlibs checkout), not only orphans
test/run.sh -o net          # the same -k first, then the tests (only when nothing else is testing)
test/run.sh -d ubuntu2204:latest -s "bash zsh dash" data   # in a docker container; see "Docker test images"
```

Run it after any change, in every shell of `test/shells.conf` (`bash` is `/opt/homebrew/bin/bash`,
5.x; `bash3` is `/bin/bash`, 3.2; `zsh`; `dash` is `/bin/dash`; `ksh` is `/bin/ksh`, ksh93; a library a shell's `skip=` names reports one `SKIP all` entry per test
file there). It exits non-zero only on a real
failure.

- **HTTPS tests need a TLS 1.3-capable python3.** The `python3` first on PATH here is Apple's LibreSSL
  build and cannot serve TLS 1.3, so those tests skip. `/opt/homebrew/bin/python3` has OpenSSL 3 and
  works: run `PATH=/opt/homebrew/bin:$PATH test/run.sh ...` to exercise them.

- **A full run leaves out the heavy tests:** `test/run.sh -X shlibs.export -X cmd.wget -X cmd.curl`.
  These three build and run bundles or drive whole HTTP(S) clients and dominate a run (cmd.curl alone
  takes about 10 minutes under `dash`, where it uses the pure-shell TLS engine). Run them only when the
  change can affect them: lib/shlibs/export or lib/shlibs/_bundle and what a bundle carries, lib/cmd/wget
  or lib/cmd/curl, or the networking they use (net.http, net.tls, net.tcp). Then run them on their own
  (`test/run.sh shlibs.export cmd.wget cmd.curl`).

- **No test process may outlive its run.** A test that exits or crashes before its `teardown`, or a run
  that is killed, leaves its servers running (163 had piled up in an afternoon). Before you start tests,
  check with `test/orphans.sh` (status 1 when it finds any): it lists every test server, fixture,
  `openssl s_server`, harness, connection helper (`shlibs-ext-supervise`) and watchdog
  (`shlibs-ext-watchdog`, `shlibs-ext-handshakewatch`) whose `test/run.sh` is gone, and what they started.
  Stop them with `test/orphans.sh -k`, or run the tests with `test/run.sh -o`, which does that first
  and does not run when one cannot be stopped.
  Neither is automatic, because several runs may be testing at once (other agents, other terminals): a
  run whose `run.sh` is still going is never touched, but a harness started without `run.sh`, or a run
  someone killed and still wants to inspect, would be. Do it when you know nothing else is testing, and
  after you have killed a run of your own. Keep any new kind of background test process recognisable
  to `test/orphans.sh`. Whenever it finds orphans it writes `test/logs/orphans-YYYYMMDD-HHMMSS-PID.log`
  (what ran it, each orphan with its parent, age, kind and working directory, and with `-k` what TERM
  stopped, what needed KILL and what survived); a clean check writes none. With `run.sh -o` the run's
  own log also records what was found.

- **Teardown runs however a test ends.** The harness runs each test in a subshell with an EXIT trap,
  so `teardown` still runs when the test (or `setup`) calls `exit`, fails with a shell error, or is
  stopped: a signal to the harness (run.sh stopping, a timeout, ^C) is passed on to the running test
  and its child processes. zsh is the exception: an expansion error such as `${x?}` ends its subshell
  without running any trap. So a test that starts a background process also registers it with
  `t_track PID` (the servers in test/support do): after every test the harness stops whatever it
  registered that is still running, in every shell, even when the test's shell was killed outright.
  Stopping a run (^C, a TERM to run.sh) stops every job's whole process tree, and KILLs what has not
  ended 2 s after the TERM; a job over the time limit (`-T`, default 900 s) is stopped the same way and
  reported as a file that did not run to completion, naming the test that was running.

- **No timing guesses in tests.** Tests run ten at a time, beside other runs, on a host that may be
  busy, so a test must not assume how long another process takes:
  - `wait` for it when it is the test's own child (a fixture that exits once it has answered; a watchdog,
    with `proc.watchdog.wait`; `proc.wait` for one started with `proc.start`), never a fixed `sleep`.
    A process that must be ready before the test goes on (its trap set, its child started) says so on a
    latch the test holds (`proc.latch.hold`, then `proc.latch.wait`; test/unit/proc/_helpers.sh).  Only for
    what no process announces (a process that is not the test's child leaving the process list, a file another
    process writes, a process that has exec'd) poll, with `proc.gone PID SECONDS` or `proc.until [-t SECONDS]
    CMD...` (a function for a negation), whose bound only limits how long a failure takes to show.  The framework
    has no waiting helpers of its own: tests use lib/proc, as library code does.
    `sleep` stays for what a test means to be slow (a writer that sends half, then the rest a second
    later).
  - a FIFO the test opens: never pair it with a background peer that exits at once.  The peer's exit
    (SIGCHLD) can arrive while the test's shell is still in its `open`, and bash 5 restarts that open,
    which then waits forever for a peer that is gone (bash 3.2 fails it with EINTR): a full run under
    load hung in net.tcp.write's test this way.  Read a command's output on a descriptor with
    `proc.popen FDVAR HANDLEVAR CMD...` and `proc.wait` (its writer cannot exit before the open has returned); for a
    test that needs the FIFO's path, the writer waits on a latch the test releases after the reader is done
    (fs.file.hash's test: `( printf abc >p; proc.latch.wait "$go" ) &`); for a FIFO whose reader is gone,
    open the read end in the test itself with `io.fd.open VAR rw FIFO`, which never waits, then close
    it.  The same rules hold for library code (lib/io/fd/DESIGN.md, "FIFOs").
  - a check that counts processes with `ps`: ps lists the whole host, this file running in another
    shell at the same time included, so give the process an argument of this run's own (`sleep 7.$$`).
  - a server: one that reports the port it got (the python fixtures in test/support, `s_server -accept 0`
    read back with lsof), not a fixed port and a sleep.

- **Output arrives per shell, at the end of that shell's run**, not test by test: an empty output means
  "still running", not "hung". A plain run prints only failures and the summary; `-v` lists every test.
- **Every run writes a log**, `test/logs/YYYYMMDD-HHMMSS-PID.log` (its path is the first line run.sh
  prints; git ignores the directory; logs older than 24 hours are removed when a run starts). It has the
  command line, start time, host, git commit, shells, jobs and files; a timestamped `start`/`done` line
  for each job as it happens; every result with its detail (as `-v -x` would show it), whatever the
  options; then the summary, end time and exit status, or `stopped before it finished`.
  - **Think a run is stuck?** Read its log, don't guess: a `start job K` with no `done job K` is still
    running; that line names the job's output file, whose last `@@ RUN name` is the test in progress
    (`@@ PASS`/`@@ FAIL` lines above it are the ones finished), e.g.
    `grep '^@@' /tmp/shlibs-run.XXXX/K.out | tail -2`.
  - **Need an earlier result?** Read the log (`ls -t test/logs | head`) instead of running the tests again.
- **Some libraries take minutes**: `test/run.sh crypto net.tls` is a couple of minutes over the shells
  (each `net.tls` test does real handshakes against a local server), and more with `net.http` and `cmd`. If
  your tool has a time limit per command, start it detached and poll its log in test/logs:
  `(nohup test/run.sh crypto net.tls >/tmp/t.log 2>&1 </dev/null &)`, then `head -1 /tmp/t.log` names
  the log; look there for `finished:` (or `== summary ==` in /tmp/t.log).
  While iterating, run one shell and one function: `test/run.sh -v -s bash crypto.kx.x25519`.
- The pure-shell crypto and x509 tests run in `bash` and `zsh`; the tls tests also run in `dash` (
  with a TCP connector). The remaining shells check the status-2 stub and skip the rest
  (`only_pure || return 0`, `pure_crypto`, in `test/unit/crypto/_helpers.sh`).
  Inside such a test bash arrays may be used directly (`U=("${S[@]}")`); note that `data.array.copy`
  refuses a destination that already exists. A test file lives at `test/unit/<library>/<function>.test.sh`:

```sh
# import: data.map
setup() { data.map.global T; }                       # optional; teardown() too
test_roundtrip() {
    data.map.set T color blue
    data.map.get T color r
    assert_eq blue "$r"
}
```

- Assertions: `assert_eq`, `assert_ne`, `assert_empty`, `assert_nonempty`,
  `assert_contains`, `assert_match`, `assert_ok`, `assert_fails`, `assert_rc N 'cmd'`,
  `assert_out EXPECTED 'cmd'`, `assert_file`, `assert_no_vars PREFIX`, `fail`. `run 'cmd'` captures `OUT`,
  `OUTL` (trailing newlines removed), `ERR` and `RC` in the current shell.
- One module per `# import:` line: the harness passes the whole line to `shlibs.import` as one name.
- Pass shlibs functions to `run`/`assert_*` as a string, not as `"$@"`: aliases expand
  only when the text is parsed.
- `# import:` header lines make the harness import before the file is read.
- `xfail_on "shells" "reason"` marks a known bug (reported, not a failure; reported
  as XPASS when it starts passing, so remove the marker). `skip_on "shells" "reason" && return 0`
  skips. `test/run.sh -x` lists every known bug with its reason.
- Only syntax common to bash 3, bash 4+ and zsh is allowed in `test/framework`, and it must parse in dash
  and ksh93 (which read a whole file before running it: zsh-only expansions go in an `eval` string).
  A test file is read with `.`, and in ksh through `shlibs.source` (`__t_source`), like a module.
  Shell differences belong in `test/framework/compat.sh`.
- `assert_no_vars PREFIX [MSG]` fails when any variable whose name starts with PREFIX is set, and
  lists them: use it for code that must clean up after itself (`data.map.undeclare`,
  `data.array.undeclare`, `json.free`). It reads the names with `compgen -v` (bash) or
  `${(k)parameters}` (zsh) in `test/framework/compat.sh`, not with `set`, which also prints function
  bodies, so a test's own source text would match.
- Fixtures: each test runs in its own scratch directory (`$TEST_DIR`, also the cwd);
  `$TEST_ROOT` is the repository. Fixed data lives in `test/support` (`sig_vectors.txt`: ECDSA and
  RSA signatures, valid and invalid, one per line; a test reads it with `while read`).
- **Check an algorithm against an independent implementation, not only the vectors already in the
  test.** The published vectors are few and miss the boundaries: the SHA-384 test passed with a
  padding bug that only messages of 112 to 119 bytes showed. When rewriting a primitive, compare
  every input length from 0 past two blocks, and a few dozen random inputs, with a reference
  (`sha256sum`, `openssl`, Python's `cryptography` or a twenty-line Python model), include inputs the
  specification singles out (unreduced values, zero, the modulus itself, in-place output where OUT
  is one of the inputs), check invalid inputs are rejected as well as valid ones accepted, and run
  once under `set -e`. Then put the cases that would have caught a mistake into the unit test.

### Docker test images

`test/run.sh -d IMAGE ...` runs the same command line inside a container of IMAGE, with the tree
mounted at its own path, as the host's user (not root). There the shells are the names in `-s` (or
every name in `test/shells.conf`) taken as commands on the image's PATH, not the paths
`test/shells.conf` gives; a name the image lacks is skipped (`bash3` is there only in an image that installs it, as
`ubuntu2204:latest` does, built from `test/src/bash-3.2.tar.gz`), and `skip=` still applies.

When `test/docker/IMAGE` exists, it is IMAGE's Dockerfile, and run.sh builds IMAGE from it before the
run whenever the file changed since IMAGE was last built, or IMAGE is missing. The image's
`shlibs.test.dockerfile` label records what it was built from (the file's `cksum` and the uid:gid);
`docker image rm IMAGE` forces a rebuild. An IMAGE with no file there (`-d ubuntu:24.04`) is used as
it is, so it has only what the stock image has (no zsh, ksh or tools).

To add a test environment:

1. Create `test/docker/IMAGE`, named exactly as you will write it after `-d`, tag included:
   `test/docker/fedora41:latest` for `-d fedora41:latest` (`-d fedora41` would look for
   `test/docker/fedora41`). Start from `test/docker/ubuntu2204:latest`.
2. Keep its user lines: `ARG USER_UID` and `ARG USER_GID` (run.sh passes the host's `id -u`/`id -g`)
   and a user made with them (`useradd -o -u "$USER_UID" -g "$USER_GID" -m`, creating the group
   first if the gid is not in the image), so tests of unreadable files fail as they should and
   the logs belong to the host user.
3. Install `bash` (run.sh runs as `bash test/run.sh` inside), the shells to test under their
   `test/shells.conf` names (`zsh`, `ksh`; `sh` is the image's own `/bin/sh`), `locales` with
   `en_US.UTF-8`, `tzdata`, and the lib/ext tool providers the tests exercise: `perl` (full, not
   `perl-base`), `python3`, `openssl`, `gnutls-cli`, `socat`, `nc`, `ncat`, `hexdump`. Say in a comment
   why each one is there, as the ubuntu2204 file does. Programs go in the image, never on the host.
4. Do not copy the tree in or set an ENTRYPOINT: the tree is mounted at run time and run.sh gives
   the command. The build context is `test/docker`, so a `COPY` can only take files from there.
5. Try it on something small first (the first run builds the image, which takes minutes):
   `test/run.sh -d IMAGE -s bash version`, then each shell, then a full run with the usual
   `-X shlibs.export -X cmd.wget -X cmd.curl`. A test that fails only in the image is a real result
   (a different tool version or `dash`): fix the library or mark it `xfail_on`, as on the host.

### Performance tests

Every module has a performance test: a `test_perf` function in its test file (any `test_perf*` name
works). The harness fails a module's test file that has none, where a module is `lib/<library>/<function>`
or a per-shell variant of it.

```sh
test_perf() {
    data.map.global T; data.map.set T color blue
    assert_perf 50 500 'data.map.get T color r'       # at most 50 us per call, over 500 calls
}
```

- `assert_perf MAX_US N 'cmd' [LABEL]` runs `cmd` N times, best of 3, minus the cost of the empty loop,
  and fails when one call costs more than MAX_US microseconds. `perf N 'cmd'` only measures (`PERF_US`).
  `run.sh -v` prints each figure next to its budget.
- Use the output-variable form of the function, as hot paths do, and pick N so the test takes well
  under a second (500 for builtin-only calls, 10 to 50 for calls that fork).
- Budget: about 4 times the measured cost (8 times for work that grows with the input), rounded up to 50, 100, 250, 500,
  1000, 2500 ... and at least 50 for a call that runs no process. 50 us is far below one fork (about
  750 us), so a budget that tight catches a subshell or external command added to a hot path. Where a shell runs a
  slower implementation (bash 3.2 using the portable map, or `tr` for `str.lower`), give that shell its own
  budget with a `case $TEST_SHELL` and say why in a comment. When a function gets faster, lower its budget.
- `TEST_PERF_SCALE` (`run.sh -p`) multiplies every budget: use it on slow hardware (a G5) rather than
  raising budgets in the tests.
- The host is shared, so a timing result only counts when nothing else is loading it. Before any job
  starts, `run.sh` reads the 1-minute load average; above half the CPUs (`-L MAX`, `TEST_BUSY_LOAD`) the
  `test_perf*` tests, and the tests that call `skip_if_busy REASON` (any test whose result depends on
  time, such as the ones through the `connect_proxy` fixture, which closes a tunnel idle for 15 s), are
  reported as skipped with the load, and the log records the load at the start and the end. Do not
  pass `-L off` to get a result on a busy host, and never put load on the host to test with without
  asking first.
- Clock: `time.now` (`lib/time/now*`): `$EPOCHREALTIME` in bash 5+, `zsh/datetime` in zsh, perl's
  `Time::HiRes` elsewhere (one process per reading). Without a sub-second clock the perf tests are skipped.

### Benchmarks

`test/run.sh -b [LIBRARY...]` runs `test/bench/<library>.bench.sh` instead of the unit tests and shows the
figures (it implies `-v`). A benchmark is an ordinary harness test file: `setup`, `test_*` functions, the
same assertions, timed with `perf`, figures reported with `note MSG`. Its tests compare a library with the
shell's own feature and report the figures; they fail only on a wrong result, never on a time (budgets
belong in the unit tests' `test_perf`). Benchmarks are not part of a plain `test/run.sh`, and need no `test_perf`.
Shell-only syntax goes in strings that are eval'd only in that shell, as in `test/bench/data.map.bench.sh`.

## Performance

`test/run.sh -b map` compares `data.map.*` with native associative arrays (see Benchmarks above; numbers in
`lib/data/map/DESIGN.md`). A function call that does an `eval` costs a few microseconds, a native
array access a fraction of one, a subshell about 750 us. Do not add per-call `eval` dispatch or subshells on
hot paths; give a function an output variable, and a native `.bash`/`.zsh` file where the default is slow.

### What bash code costs (measured while speeding up lib/crypto and lib/crypto/x509)

The unit of cost is the **command**: a simple command, an assignment, one loop iteration or one
function call is a few microseconds each (a call with namerefs more), almost regardless of what it
does. Arithmetic *inside* one `((...))` is far cheaper, well under a microsecond per operator. So
compute-heavy code is made fast by doing more per command, not by cleverer arithmetic:

- **One `((...))` with comma operators instead of many statements.** A SHA round, an AES block, an
  elliptic-curve point doubling are each a single arithmetic command. Splitting a 64-bit quantity
  into halves handled by helper functions, or calling a function per rotation, is what made the first
  versions 15 to 40 times slower.
- **An expression can live in a variable.** In arithmetic, a variable whose value is not a number is
  evaluated as an expression, in place: `e='a=b+c,d=a*2,1'; ((e))`. That is a subroutine with no call,
  working on the caller's variables by name. Hot paths keep such strings in globals, generated once
  (at load for short ones, on first use for long ones: `__crypto_kx_x25519_init`,
  `__crypto_sig_ec_init`) from a readable template rather than written out by hand.
- **End every such command with `,1`.** `((x))` has status 1 when the value is 0, which ends a script
  under `set -e`, and the last assignment of a hash round or a limb can perfectly well be 0.
- **Scalars beat array elements.** `_p3` is a name lookup; `_p[3]` also evaluates a subscript. The big
  arithmetic uses one scalar per limb (`_p0`.. `_p9`), declared with `local "${names[@]}"`.
- **Arithmetic is signed 64-bit and wraps** (relied on for SHA-512 words); `>>` is an arithmetic
  shift, so mask after shifting right what may have the top bit set; products of limbs must be planned
  to stay below 2^63 (29-bit limbs for a sum of up to 31 products, 26-bit for hundreds). Operator
  precedence is C's: `+` binds tighter than `<<` `>>`, then `&`, `^`, `|`.
- **Long strings are slow in three ways.** `${#s}` in a loop condition and `${s:i:n}` far into a long
  string are each O(length), so a per-character loop over a few kilobytes is quadratic (hex decoding
  4 KB took 200 ms): take the length once and cut the string into pieces of a few hundred
  characters first. `${s//X/y}` on a 100 KB string takes about half a second: generate text with the
  right names in it rather than substituting into a template of that size; in bash 3.2 it is far
  worse (replacing the commas of a 35 KB string: 91 ms in bash 5, 17 s in bash 3.2). And any
  expansion copies the variable, a test included (`[ -n "$big" ]`: 0.8 ms on 140 KB), so a loop that
  looks at a long string once per step is quadratic however cheap the step (GUIDE.md, "Long strings
  and long lists"). Appending (`s+=...`, `a+=(...)`) is fine.
- **One `printf` for a whole array** (`printf -v s '%02x' "${a[@]}"`) instead of a loop; guard the empty
  array, for which printf still prints the format once.
- **Read only what is needed.** Base64-decoding and parsing every certificate of a CA bundle took 4 s;
  searching the undecoded text for the wanted name and decoding the one match takes milliseconds.
- **Unrolling and micro-tuning rarely pay**: unrolling eight SHA-256 rounds per command gained 12%,
  restructuring a 16-element loop nothing. Measure first (`EPOCHREALTIME` around a loop) and keep the
  readable form unless the gain is large.
- Things that only look like the cost: text length of an expression (halving the characters of the
  P-384 formulas saved 15%; the number of multiplications is what counts), and `local -i`.

Two cautions that come with this style: locals of a function that takes variable names must be
prefixed (`_x_t`, `_gc_i`: the generated expressions use short names such as `_a0`, so a caller's
array called `a` or `i` must not be shadowed), and an unquoted `$var` that is meant to split
(`arr=($string)`) depends on the caller's `IFS`: set `local IFS=$' \t\n'` first or avoid it.

### Finding where the time goes

Do not guess: the 99 s of a `./curl --tls bash` fetch were 95 s of certificate signature checks, not
the handshake that had just been optimized. Cheap ways to split a run:

- `TLS_DEBUG=1` prints the stages of the TLS code on stderr; pipe them through a loop that stamps each
  line: `... 2>&1 >/dev/null | while IFS= read -r l; do printf '%s %s\n' "$EPOCHREALTIME" "$l"; done`.
- Compare variants of the command: `-k` (no certificate check) against the default separates the
  handshake from the verification; `--help` shows the start-up cost.
- Do not use `set -x` on the crypto code: every arithmetic command prints an expression of many
  kilobytes.

## Working in this repository

- Write generated files with the file-writing tool, or a here-document with a delimiter
  that cannot appear inside the file (a nested `EOF` ends the outer one early).
- Keep scratch work in `/tmp`; do not leave test files or backups in the tree.
- Programs must not be installed on the owner's machine. Reference implementations for checking
  (Python, openssl) are used where they already are; nothing in `lib/` may depend on them beyond what a
  module's DESIGN.md says.
- A change to a module updates, in the same change: its `DESIGN.md` (decisions, measured times), its
  unit test (new cases, and a lower `test_perf` budget when it got faster), and any other DESIGN.md
  that quotes its timings (lib/net/tls quotes lib/crypto's).
- When replacing an algorithm whose answer matters (a signature check), say in the DESIGN.md how the
  new code relates to the old: lib/crypto/sig keeps the original array code as the fallback for the
  cases the fast code does not handle, and a test checks that the two agree.
- When a test finds a library bug, fix the library or mark the test `xfail_on` with a
  reason that names the cause. Do not weaken the assertion.
