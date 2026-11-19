# lib/net/tcp: network transport

TCP connections and whole request/response exchanges over TCP or TLS, for lib/net/http and anything else
that talks to a server. Adapted from bashcurl's `bash_net.sh`, which was bash-only and used `/dev/tcp`.

| function | meaning | files |
|---|---|---|
| `net.tcp.deadline SECONDS [OUTVAR]` | the absolute deadline SECONDS (a decimal) from now, in ms since the epoch; empty or 0 gives 0, "none" | default only (`time.now`) |
| `net.tcp.open HOST PORT FDVAR` | open a TCP connection; its descriptor in FDVAR. Status 1 connect failed, 2 the shell has no sockets | default fails (2); `.bash` `exec {fd}<>/dev/tcp` (bash 3.2: the first free fd from 10, with `eval`); `.zsh` `ztcp` |
| `net.tcp.close FD` | close a descriptor from `net.tcp.open` | default `eval "exec N>&-"`; `.bash` `exec {fd}>&-`; `.zsh` `ztcp -c` |
| `net.tcp.send FD STRING`, `net.tcp.sendfile FD FILE`, `net.tcp.sendbytes FD ARRAY` | write a string, a file (`cmd.cat`) or a byte array (`data.bytes.write`) | default only |
| `net.tcp.recv FD COUNT ARRAY` | exactly COUNT bytes, NULs included, into a byte array; status 1 at end of stream | default `dd bs=1` and `od`; `.bash` `read -r -d '' -n`; `.zsh` `read -k`, then one printf for all the bytes (a loop appending to a string took 1.7 s for 16 KB, the printf 10 ms) |
| `net.tcp.capture [-d DL] [-e ERRVAR] FD FILE` | copy everything until the peer closes to FILE | default `cmd.cat` (under the watchdog with `-d`); `.bash` a `read -t` loop |
| `net.tcp.exchange [-c CT] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | connect, send the file REQ, save the whole reply in RESP | default `nc`; `.bash` `/dev/tcp` (a coproc worker when there are limits); `.zsh` `ztcp`, or `nc` when there are limits |
| `net.tls.openssl [-k] [-C CA] [-x PROXY] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | the same over TLS | default only: `openssl s_client` |

Status 0 ok; 1 the network operation failed (ERRVAR, from `-e`, gets the message); 2 bad options,
arguments, descriptor or name, or a missing facility (no sockets in POSIX sh).

Messages: `failed to connect to H:P`, `connection timed out`, `maximum time exceeded`,
`failed writing TCP request`, `failed while exchanging TCP data`, `socket read failed`, `nc is required`,
`openssl is required for https`, `TLS connection failed`.

## Decisions

- **Deadlines are absolute** (`net.tcp.deadline`), so one `-m` time limit in lib/net/http covers the request and
  every redirect. `-c` (connect timeout) is relative and per connection.
- **Which shells have sockets.** bash has `/dev/tcp`, zsh the `zsh/net/tcp` module (`ztcp`); POSIX sh
  has neither, so `open` fails with status 2 and `exchange` uses `nc`, as bash 3.2 does when there are
  time limits it cannot enforce (no coproc). `nc -w` takes whole seconds, so the connect timeout is
  rounded up and the deadline is kept by the watchdog.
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
  from the same socket. `dd bs=1` is the only portable way not to read ahead; bash and zsh do it with
  `read`, where a short `read -d ''` means a NUL.
- **TLS uses openssl.** `net.tls.openssl` passes `-servername` unless HOST is an IPv4 address, and checks
  the certificate with `-verify_return_error` plus `-verify_hostname` or `-verify_ip` (`-k` turns this
  off). The request file is s_client's stdin (`<REQ`, no pipe or subshell: it used to be
  `{ cmd.cat REQ; :; } | openssl ...`); `-quiet` implies `-ign_eof`, so the end of the request does not
  close the connection before the reply. The pure-bash TLS 1.3 engine is lib/net/tls.

`recv.zsh` keeps its working array in `data.array` form, as required for arrays in `lib`.

Tests: `test/unit/net` (fixtures from `test/support/net.sh`: a Python TCP server; tests skip without
python3, and the socket tests skip in sh).
