# lib/net/tcp: network transport

TCP connections and whole request/response exchanges over TCP or TLS, for lib/net/http and anything else
that talks to a server. Adapted from bashcurl's `bash_net.sh`, which was bash-only and used `/dev/tcp`.

| function | meaning | files |
|---|---|---|
| `net.tcp.deadline SECONDS [OUTVAR]` | the absolute deadline SECONDS (a decimal) from now, in ms since the epoch; empty or 0 gives 0, "none" | default only (`time.now`) |
| `net.tcp.open HOST PORT FDVAR` | open a TCP connection; its descriptor in FDVAR. Status 1 connect failed, 2 bad arguments or a missing connector | default fails (2); `.bash` `exec {fd}<>/dev/tcp` (bash 3.2: the first free fd from 10, with `eval`); `.zsh` `ztcp`; `.sh` a two-FIFO connector handle (below) |
| `net.tcp.close FD` | close a descriptor from `net.tcp.open` | default `eval "exec N>&-"`; `.bash` `exec {fd}>&-`; `.zsh` `ztcp -c`; `.sh` closes both FIFO ends, drains, stops the helper and removes its files |
| `net.tcp.send FD STRING`, `net.tcp.sendfile FD FILE`, `net.tcp.sendbytes FD ARRAY` | write a string, a file (`cmd.cat`) or a byte array (`data.bytes.write`) | default only; `.sh` writes to the handle's WFD |
| `net.tcp.recv FD COUNT ARRAY` | exactly COUNT bytes, NULs included, into a byte array; status 1 at end of stream | default `dd bs=1` and `od`; `.bash` `read -r -d '' -n`; `.zsh` `read -k`, then one printf for all the bytes (a loop appending to a string took 1.7 s for 16 KB, the printf 10 ms); `.sh` reads the handle's RFD with `od -N` (one process rather than `dd|od`) |
| `net.tcp.capture [-d DL] [-e ERRVAR] FD FILE` | copy everything until the peer closes to FILE | default `cmd.cat` (under the watchdog with `-d`); `.bash` a `read -t` loop; `.sh` reads the handle's RFD |
| `net.tcp.exchange [-c CT] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | connect, send the file REQ, save the whole reply in RESP | default `net.tcp.tool`'s program; `.bash` `/dev/tcp` (a coproc worker when there are limits); `.zsh` `ztcp`, or `net.tcp.tool`'s program when there are limits |
| `net.tcp.tool [-c SECS] HOST PORT OUTVAR` | the command that connects (stdin to the connection, the connection to stdout), as quoted words for `eval "set -- $OUTVAR"`; `TCP_ERROR` when none is installed | default only: `nc`, `ncat` or `socat`, by the setting `net.tcp.tool` (below) |
| `net.tcp.sleepsecs SECONDS [OUTVAR]` | SECONDS as an operand this system's `sleep` takes: unchanged, or rounded up to whole seconds where `sleep` takes no fractions | default only (one `sleep 0.01`, once per shell) |
| `net.tls.openssl [-k] [-C CA] [-x PROXY] [-c SECS] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | the same over TLS | default only: `openssl s_client` |

Status 0 ok; 1 the network operation failed (ERRVAR, from `-e`, gets the message); 2 bad options,
arguments, descriptor or name, or a missing connector. In sh, `open` puts an opaque handle in FDVAR
rather than a number (below); the other `.sh` functions and the shell TLS engine understand it.

Messages: `failed to connect to H:P`, `connection timed out`, `maximum time exceeded`,
`failed writing TCP request`, `failed while exchanging TCP data`, `socket read failed`, `nc, ncat or socat is required`
(or `ncat is required` ... when the setting names one),
`openssl is required for https`, `certificate verification failed: REASON`, `TLS connection failed`.

## Decisions

- **Deadlines are absolute** (`net.tcp.deadline`), so one `-m` time limit in lib/net/http covers the request and
  every redirect. `-c` (connect timeout) is relative and per connection.
- **Which shells have sockets.** bash has `/dev/tcp`, zsh the `zsh/net/tcp` module (`ztcp`); POSIX sh
  has neither. `exchange` uses a program in sh, as bash 3.2 does when there are time limits it cannot
  enforce (no coproc). `nc -w` takes whole seconds, so the connect timeout is rounded up and the deadline
  is kept by the watchdog. The sh `open` does not emulate a socket: it makes a real connection with a
  helper program between two FIFOs (below), which is also what the shell TLS engine needs.
- **The program, for /bin/sh** (`net.tcp.tool`): none is POSIX, and systems differ, so it is the setting
  `net.tcp.tool`: `auto` (the default: the first of `nc`, `ncat`, `socat` installed) or one of them
  (`shlibs.set net.tcp.tool socat`, or `SHLIBS_CFG_net_tcp_tool=socat`). Tested with GNU netcat 0.7.1, the
  BSD `nc` of macOS, Nmap's `ncat` 7.99 and `socat` 1.8.1 (test/unit/net/tcp/tool.test.sh runs each one
  installed; cmd.curl's and net.requests' tests too). Each reads the reply after its input ends, until
  the server closes, except `socat`, which closes 0.5 s after its input ends and loses a slower reply
  with status 0: it gets `-t 86400`. Its `connect-timeout=` keeps decimals; `nc` and `ncat` get `-w`,
  rounded up. Callers run the command with `eval "set -- $CMD"` and `"$@"`, so one rule serves
  `net.tcp.exchange` and net.requests' helpers.
- **What /bin/sh needs**, all outside the shell: one of `nc`, `ncat`, `socat` for plain http and for the
  shell TLS engine's byte stream (`openssl s_client` remains the other https transport); `cat`, `wc`,
  `dd`, `rm`, `mv`, `mkdir` and `sed` (cmd.cat, cmd.wc, chunked bodies, temporary files, str.rematch),
  `sleep` for time limits, and `perl` (Time::HiRes) for millisecond deadlines, else `date +%s` (whole
  seconds). Never `/dev/tcp`: the default files do not touch it, and bash in POSIX mode (macOS's
  /bin/sh) does not get the `.bash` ones.
- **Fractions of a second for `sleep`.** The watchdogs sleep for decimals (`sleep 0.2`), which macOS,
  the BSDs, GNU and BusyBox take but POSIX does not require: `net.tcp.sleepsecs` rounds up to whole
  seconds where `sleep` refuses them, so a limit runs a little long but never short.
- **The watchdog** (`__net_tcp_limited MS CMD...` in `deadline`) runs CMD in the background and a subshell
  that sleeps (in a killable `sleep`) and kills it; status 124 on time out. A background command in a
  non-interactive shell has `/dev/null` as stdin, so CMD must be a function that does its own
  redirections (`__net_tcp_exchange_nc_run`, `__net_tcp_capture_run`), never a redirection on the caller's side.
  Pass function names (`__cmd_cat`), not aliases: aliases do not expand from `"$@"`.
- **Shared internal helpers (an allowed exception to calling `__` functions).** `deadline` also
  defines `__net_tcp_now_ms`, `__net_tcp_secs_to_ms`, `__net_tcp_ms_to_secs` and `__net_tcp_limited`,
  and the other network modules call them directly: `net.tls.openssl` (the watchdog for `-d`),
  `net.http.fetch`, `cmd.curl` and `cmd.wget` (seconds to milliseconds). They pass results in fixed
  variables and take function names as commands, so they are not public API. A module that uses them
  imports `net.tcp.deadline` (directly, or through `net.http`). Rename them only together with those callers.
- **`recv` reads exactly COUNT bytes**, so a TLS record reader can take a header and then its body
  from the same socket. The portable default uses `dd bs=1` because it is the only way not to read
  ahead into the next record. `recv.sh` (the dash FIFO handle) reads with `dd bs=K count=1`, one
  `read(2)` of at most the K bytes still wanted, repeated when a pipe returns fewer; usually one `dd|od`
  pair per call, about 2.7 ms under dash whatever COUNT is up to 4 KB. It used `od -N COUNT` (1.85 ms),
  on the reasoning that a FIFO needs no `dd`, but `od` reads through stdio: on any pipe it consumes all
  the bytes already there and prints only COUNT, so a TLS header read swallowed the record behind it and
  the next read waited forever (the dash `net.tls` and `curl`/`wget` hangs, 2026-11). bash and zsh use
  `read`, where a short `read -d ''` means a NUL.
- **TLS uses openssl.** `net.tls.openssl` passes `-servername` unless HOST is an IPv4 address, and checks
  the certificate with `-verify 10 -verify_return_error` plus `-verify_hostname` or `-verify_ip` (`-k`
  turns this off). The request file is s_client's stdin (`<REQ`, no pipe or subshell: it used to be
  `{ cmd.cat REQ; :; } | openssl ...`); `-quiet` implies `-ign_eof`, so the end of the request does not
  close the connection before the reply. The shell TLS 1.3 engine is lib/net/tls.
- **Which openssl.** What `s_client` can do is probed once per shell (`s_client -help`), and the code
  follows it; tested with OpenSSL 3.3, 3.5, 3.6 and LibreSSL 3.3 (macOS's /usr/bin/openssl):
  - OpenSSL 3 calls a server that closes without close_notify (common, and what test/support/http_server.py
    does) an error after the whole response: `-ignore_unexpected_eof` where it exists. A cut-off body is
    still caught by lib/net/http, which checks the response's framing. LibreSSL and OpenSSL 1.1 do not
    treat it as an error.
  - LibreSSL checks no certificate without `-verify DEPTH` (`-verify_return_error` alone accepts any), and
    has no `-verify_hostname` or `-verify_ip`. There the chain is s_client's to check and the name is
    checked in shell code: `-sess_out` writes the session of the same connection, whose DER has the peer
    certificate in its `[3]` field; `net.tls._hostcheck` (imported only then: it loads lib/crypto/x509)
    parses it with `crypto.x509.parse` and checks it with `crypto.x509.hostmatch`, and RESPONSE_FILE is
    emptied when it does not match. About 60 ms in bash and 250 ms in sh.
  - **Messages** come from s_client's stderr: its first `verify error:num=N:REASON` (unless `-k`, where
    s_client reports and goes on) is `certificate verification failed: REASON`; a refused or unreachable
    host is `failed to connect to H:P`; else `TLS connection failed`.
  - **`-c`**: s_client has no connect time limit. With `-c`, a watchdog kills it when, at the limit, it has
    shown no sign of a handshake (a `depth=`, `verify return:` or `verify error:` line, or data);
    `connection timed out`. `-d` covers the whole exchange, as before.

## The sh connection handle

A dash descriptor cannot be both ends of a socket, so `open.sh` puts
`RFD WFD HELPERPID PREFIX` in FDVAR: `RFD` reads the helper's stdout FIFO, `WFD` writes its stdin FIFO,
`HELPERPID` is the supervisor, and `PREFIX` is the last field (so it may contain spaces). The first
three fields are validated as numbers and the rest is the prefix; a plain numeric fd is also accepted,
so callers shared with other shells keep working. FDs are probed in subshells and chosen from 3..9:
dash exits on a failed redirection in a compound condition, and its `exec` refuses descriptors above 9.
`__net_tcp_sh_rfd`, `__net_tcp_sh_wfd` and `__net_tcp_sh_closefds` are the internal helpers used by the
`.sh` variants and by lib/net/tls's background verifier. `__net_tcp_sh_open_at HOST PORT PREFIX FDVAR`
does the same open in a caller's existing directory; lib/net/requests uses it with one of its session
slots, so the PREFIX in the handle is the prefix its connection record already uses.

The supervisor records the connector's pid and exit status in `PREFIX.child` and `PREFIX.status`. After
a short 30 ms grace, `open` treats a zero status (the server closed at once) and a still-live connector
as success, and a nonzero status as a refused connection. This keeps the exact `failed to connect to
H:P` message in callers. `close.sh` closes `WFD` first and waits up to 200 ms for the connector to exit
so a final reply or capture file is not lost, then stops the supervisor and removes `PREFIX` and all
its sibling files. `net.requests` keeps its own helper transport and is unaffected.

With `auto`, `open.sh` prefers `ncat`, then `socat`, then `nc`: GNU `nc` resets the connection on stdin
EOF rather than shutting down its write side, so a server waiting for EOF loses its reply (the
`sendfile`/`sendbytes` test caught this). An explicit `net.tcp.tool` setting is still honoured.
Measured with the sh test suite: `open` to a refused port about 50 ms (budget 100 ms), `exchange`
about 5.5 ms (budget 30 ms), `tool` about 60 us, `sleepsecs` about 9 us. The extra cost of `open` is
the helper, two FIFOs, the supervisor and the refusal probe; no shell loop is involved in the byte path.

`recv.zsh` keeps its working array in `data.array` form, as required for arrays in `lib`.

Tests: `test/unit/net` (fixtures from `test/support/net.sh`: a Python TCP server; tests skip without
python3). All the TCP tests run in sh as well as the other shells: the `open` tests use the two-FIFO
handle and check real byte transfers, and the exchange/tool tests still use `net.tcp.tool`'s program.
