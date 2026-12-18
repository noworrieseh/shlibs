<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/tcp: network transport

TCP connections and whole request/response exchanges over TCP or TLS, for lib/net/http/requests, the deprecated lib/deprecated/net/http/client and anything else
that talks to a server. Adapted from bashcurl's `bash_net.sh`, which was bash-only and used `/dev/tcp`.

| function | meaning | files |
|---|---|---|
| `net.tcp.deadline SECONDS [OUTVAR]` | the absolute deadline SECONDS (a decimal) from now, in ms since the epoch; empty or 0 gives 0, "none" | default only (`time.now`) |
| `net.tcp.open HOST PORT FDVAR` | open a TCP connection; its descriptor in FDVAR. Status 1 connect failed, 2 bad arguments or a missing connector | default fails (2); `.bash` `exec {fd}<>/dev/tcp` (bash 3.2: the first free fd from 10, with `eval`); `.zsh` `ztcp`; `.dash` a two-FIFO connector handle (below); `.ksh` `exec {fd}<>/dev/tcp`, the descriptor added to io.fd's list for `io.fd.closefrom` |
| `net.tcp.close FD` | close a descriptor from `net.tcp.open` | default `eval "exec N>&-"`; `.bash` `exec {fd}>&-`; `.zsh` `ztcp -c`; `.dash` closes both FIFO ends, drains, stops the helper and removes its files; `.ksh` `io.fd.close` |
| `net.tcp.send FD STRING`, `net.tcp.sendfile FD FILE`, `net.tcp.sendbytes FD ARRAY` | write a string, a file (`fs.file.copyout`) or a byte array (`data.bytes.write`) | default only; `.dash` writes to the handle's WFD |
| `net.tcp.recv FD COUNT ARRAY` | exactly COUNT bytes, NULs included, into a byte array; status 1 at end of stream (the array untouched) | one default for every shell: `io.fd.readwords` (lib/io: `read -n` in bash up to 256 bytes, `read -k` in zsh up to 16384, `dd \| od` above and in sh), then one `str.words` only when all COUNT came; `.dash` resolves the handle to its RFD first |
| `net.tcp.capture [-d DL] [-e ERRVAR] FD FILE` | copy everything until the peer closes to FILE | default `io.fd.copyall` (with `-d`, `cat` itself through `ext.fs.cat -x`, under the watchdog); `.bash` a `read -t` loop; `.dash` reads the handle's RFD |
| `net.tcp.exchange [-c CT] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | connect, send the file REQ, save the whole reply in RESP | default `net.tcp.tool`'s program; `.bash` `/dev/tcp` (a coproc worker when there are limits, stopped with `proc.stop -t` when it misses its time); `.zsh` `ztcp`, or `net.tcp.tool`'s program when there are limits |
| `net.tcp.recvfile FD COUNT FILE` | append exactly COUNT bytes from FD to FILE, nothing past them (HTTP bodies) | one default: `io.fd.copy FD COUNT GOT >>FILE` (lib/io: `read -n` in bash up to 4 KB, `read -k` in zsh, `dd` 64 KB at a time above and in sh); status 1 unless GOT is COUNT |
| `net.tcp.write FD TEXT [FILE]` | TEXT, then FILE's bytes, to FD in one subshell that ignores SIGPIPE: a closed peer is status 1, not the end of the script | default; `.ksh` a forked subshell that SIGPIPE ends (below) |
| `net.tcp.helper.open [-c] PREFIX HANDLEVAR COMMAND...` / `.alive HANDLE` / `.close [-d] HANDLE` | a connection through a helper program (nc, ncat, socat, an external TLS client) between the FIFOs PREFIX.in and PREFIX.out: "RFD WFD PID PREFIX"; `-c` checks that it connected, `close -d` drains and removes the files. net.tcp.open in sh is this | every shell (`io.fd`) |
| `net.tcp.tool [-c SECS] [-H] HOST PORT OUTVAR` | the command that connects (stdin to the connection, the connection to stdout), as quoted words for `eval "set -- $OUTVAR"`; `-H` for a caller that keeps reading after its input ends (prefers a tool that half-closes); `TCP_ERROR` when none is installed | default only: the setting `net.tcp.tool` (below) around `ext.tcp.connect`, which builds the command for `nc`, `ncat` or `socat` |
| `net.tls.ext [-k] [-C CA] [-x PROXY] [-c SECS] [-d DL] [-e ERRVAR] HOST PORT REQ RESP` | the same over TLS | default only: `ext.tls` |

Status 0 ok; 1 the network operation failed (ERRVAR, from `-e`, gets the message); 2 bad options,
arguments, descriptor or name, or a missing connector. In sh, `open` puts an opaque handle in FDVAR
rather than a number (below); the other `.dash` functions and the shell TLS engine understand it.

Messages: `failed to connect to H:P`, `connection timed out`, `maximum time exceeded`,
`failed writing TCP request`, `failed while exchanging TCP data`, `socket read failed`, `nc, ncat or socat is required`
(or `ncat is required` ... when the setting names one),
`the ext TLS engine is required for https`, `certificate verification failed: REASON`, `TLS connection failed`.

## Decisions

- **Deadlines are absolute** (`net.tcp.deadline`), so one `-m` time limit in lib/deprecated/net/http/client covers the request and
  every redirect. `-c` (connect timeout) is relative and per connection.
- **Which shells have sockets.** bash has `/dev/tcp`, zsh the `zsh/net/tcp` module (`ztcp`); POSIX sh
  has neither. `exchange` uses a program in sh, as bash 3.2 does when there are time limits it cannot
  enforce (no coproc). `nc -w` takes whole seconds, so the connect timeout is rounded up and the deadline
  is kept by the watchdog. The sh `open` does not emulate a socket: it makes a real connection with a
  helper program between two FIFOs (below), which is also what the shell TLS engine needs.
- **ksh93** has `/dev/tcp` as bash does: `open.ksh` opens a descriptor there, and the defaults (`recv`,
  `send`, `capture`, `recvfile`) read and write it, as in bash 3.2; `exchange` uses the program, as in sh.
  Two ksh93u+ differences mattered. A job killed by signal N has the status 256+N, so
  `proc.wait` (behind `proc.limit`) turns a status above 256 into 128+N. And `trap '' PIPE` makes its
  `printf` report no error for a write to a closed peer, and in an unforked ("virtual") subshell the
  failed write crashed ksh: `write.ksh` forks the subshell (`ulimit -t unlimited`) and lets SIGPIPE end
  it. Its `kill` builtin takes about 1.1 ms, even `kill -0`, which `net.tcp.helper.alive` pays.
- **The program, for /bin/sh** (`net.tcp.tool`): none is POSIX, and systems differ, so it is the setting
  `net.tcp.tool`: `auto` (the default: the first of `nc`, `ncat`, `socat` installed) or one of them
  (`setting.set net.tcp.tool socat`, or `SHLIBS_CFG_net_tcp_tool=socat`). The command for each program is
  built by lib/ext (`ext.tcp.connect`, `ext.tool.nc.connect`, `ext.tool.ncat.connect`, `ext.tool.socat.connect`: see its
  DESIGN.md); `net.tcp.tool` is the setting and the error message.  An explicit program replaces the
  `ext.tcp.connect` and `ext.tcp.connect_h` settings for that call, including with `-H`; lib/ext has no
  `-T` option.  Tested with GNU netcat 0.7.1, the
  BSD `nc` of macOS, Nmap's `ncat` 7.99 and `socat` 1.8.1 (test/unit/net/tcp/tool.test.sh runs each one
  installed; cmd.curl's and net.http.requests' tests too). Each reads the reply after its input ends, until
  the server closes, except `socat`, which closes 0.5 s after its input ends and loses a slower reply
  with status 0: it gets `-t 86400`. Its `connect-timeout=` keeps decimals; `nc` and `ncat` get `-w`,
  rounded up. Callers run the command with `eval "set -- $CMD"` and `"$@"`, so one rule serves
  `net.tcp.exchange` and net.http.requests' helpers.
- **What /bin/sh needs**, all outside the shell: one of `nc`, `ncat`, `socat` for plain http and for the
  shell TLS engine's byte stream (an external TLS client through `ext.tls` remains the other https transport); `cat`, `wc`,
  `dd`, `rm`, `mv`, `mkdir` and `sed` (io.fd.copyall and fs.file.copyout, chunked bodies, temporary files, str.rematch),
  `sleep` for time limits, and a clock for millisecond deadlines through `ext.time` (`date +%s%N`, else perl, else python3). Never `/dev/tcp`: the default files do not touch it, and bash in POSIX mode (macOS's
  /bin/sh) does not get the `.bash` ones.
- **Fractions of a second for `sleep`.** The watchdogs and polls sleep for decimals (`0.2`, `0.01`), which macOS,
  the BSDs, GNU and BusyBox take but POSIX does not require.  The polls use `time.sleep`, which waits in the shell in
  bash 4.1+, zsh and ksh93 (`read -t`, the builtin sleep: lib/time) and elsewhere hands a fraction the `sleep`
  program refuses to perl or python3 (lib/ext, `ext.tool.sleep.operand`).  A watchdog's sh has only the program, so
  where that takes no fraction it rounds up to whole seconds, and a limit runs a little long but never short.
  `net.tcp.sleepsecs`, which callers used to round with, was removed (2026-12-09).
- **Time limits moved to lib/proc (2026-12-09).** `net.tcp.watchdog.start`, `.stop` and `.wait` are now
  `proc.watchdog.start`, `.stop` and `.wait`, unchanged, and the private `__net_tcp_limited MS CMD...` is the public
  `proc.limit SECONDS CMD...` (capture and exchange pass it the time left, `__net_tcp_ms_to_secs`, which gives 0.000
  for a deadline already passed, so proc.limit returns 124 without running CMD). Every caller was renamed; the old
  names are gone. What follows is the history of the design, now in lib/proc/DESIGN.md.
- **The watchdog** (`proc.limit SECONDS CMD...`, formerly `__net_tcp_limited` in `deadline`) runs CMD in the background under
  `proc.watchdog.start`, with a flag file in `fs.file.tmpdir shlibs-proc`; status 124 when the flag is
  there. **CMD must be the process to stop**: the watchdog kills `$!`, so CMD is an external command or a
  function that ends by exec'ing it (`__net_tcp_exchange_nc_exec`, `__net_tcp_capture_run` through
  `ext.fs.cat -x`). A background function that runs the program as a child is a subshell, and killing it
  leaves the program running: that was the case for nc in `exchange` and the client in `net.tls.ext`
  (2026-12), which went on writing the response file after the call had returned 124. A background
  command in a non-interactive shell has `/dev/null` as stdin, so CMD does its own redirections, never a
  redirection on the caller's side. Pass function names, not aliases: aliases do not expand from `"$@"`.
  It used to be a subshell that slept and was stopped with TERM and a trap: a TERM before the trap was set
  left its `sleep` running for the whole limit (5 of 40 quick commands in dash, 2026-12), a lost one made
  `wait` block until the limit and then killed a pid already reaped, and any status above 128 (nc on
  SIGPIPE) read as a time-out.
- **Shared internal helpers (an allowed exception to calling `__` functions).** `deadline` also
  defines `__net_tcp_now_ms`, `__net_tcp_secs_to_ms` and `__net_tcp_ms_to_secs`,
  and the other network modules call them directly: `net.tls.ext` (the time left before `-d`, for its watchdog),
  `net.http.client.fetch`, `cmd.curl` and `cmd.wget` (seconds to milliseconds). They pass results in fixed
  variables and take function names as commands, so they are not public API. A module that uses them
  imports `net.tcp.deadline` (directly, or through `net.http.client`). Rename them only together with those callers.
- **`recv` reads exactly COUNT bytes**, so a TLS record reader can take a header and then its body
  from the same socket. Since IO.md stage 2 the read itself is lib/io's (`io.fd.readwords`, whose rules
  are in lib/io/DESIGN.md) and what follows is its history. The bash builtin had no size switch, so a
  16 KB TLS record cost 2.6 s to read in bash on macOS; it costs about 15 ms now. The portable default uses `dd bs=1` because it is the only way not to read
  ahead into the next record. `recv.dash` (the dash FIFO handle) reads with `dd bs=K count=1`, one
  `read(2)` of at most the K bytes still wanted, repeated when a pipe returns fewer; usually one `dd|od`
  pair per call, about 2.7 ms under dash whatever COUNT is up to 4 KB. It used `od -N COUNT` (1.85 ms),
  on the reasoning that a FIFO needs no `dd`, but `od` reads through stdio: on any pipe it consumes all
  the bytes already there and prints only COUNT, so a TLS header read swallowed the record behind it and
  the next read waited forever (the dash `net.tls` and `curl`/`wget` hangs, 2026-11). bash and zsh use
  `read`, where a short `read -d ''` means a NUL.
- **TLS uses ext.tls.** The external client is given the server name unless HOST is an IPv4 address,
  and checks the certificate with the client's verification options (`-k` turns this off). The request
  file is the client's stdin (`<REQ`, no pipe or subshell: it used to be
  `{ cmd.cat REQ; :; } | openssl ...`); for openssl, `-quiet` implies `-ign_eof`, so the end of the
  request does not close the connection before the reply. The shell TLS 1.3 engine is lib/net/tls.
- **Which external client.** The client order is the setting `ext.tls`; each client's options are
  probed once per shell (`s_client -help` for openssl), and the code follows it; tested with OpenSSL
  3.3, 3.5, 3.6 and LibreSSL 3.3 (macOS's /usr/bin/openssl):
  - OpenSSL 3 calls a server that closes without close_notify (common, and what test/support/http_server.py
    does) an error after the whole response: `-ignore_unexpected_eof` where it exists. A cut-off body is
    still caught by lib/deprecated/net/http/client, which checks the response's framing. LibreSSL and OpenSSL 1.1 do not
    treat it as an error.
  - LibreSSL checks no certificate without `-verify DEPTH` (`-verify_return_error` alone accepts any), and
    has no `-verify_hostname` or `-verify_ip`. There the chain is s_client's to check and the name is
    checked in shell code: `-sess_out` writes the session of the same connection, whose DER has the peer
    certificate in its `[3]` field; `net.tls._hostcheck` (imported only then: it loads lib/crypto/x509)
    parses it with `crypto.x509.parse` and checks it with `crypto.x509.hostmatch`, and RESPONSE_FILE is
    emptied when it does not match. About 60 ms in bash and 250 ms in sh.
  - **Messages** come from the external client's stderr (s_client's first `verify error:num=N:REASON`,
    unless `-k`, where it reports and goes on, or gnutls-cli's `certificate is NOT trusted`): a
    verification error is `certificate verification failed: REASON`; a refused or unreachable host is
    `failed to connect to H:P`; else `TLS connection failed`.
  - **`-c`**: an external client has no connect time limit. With `-c`, a watchdog kills it when, at the limit, it has
    shown no sign of a handshake (a `depth=`, `verify return:` or `verify error:` line, or data);
    `connection timed out`. `-d` covers the whole exchange, as before.

## Helper connections (`net.tcp.helper`)

The one implementation of a connection through a program between two FIFOs: net.tcp.open in sh, and
net.http.requests' `nc` and `ext` connections (net.tls.extopen) are all `net.tcp.helper.open`.

- **The supervisor** is a small `dash` (`ext.proc.supervise`; `$0` `shlibs-ext-supervise`, so test/orphans.sh
  knows it) that runs COMMAND with its stdin and stdout on the FIFOs and its stderr in PREFIX.err, waits
  for it (so one that fails, a refused port, is reaped at once instead of left a zombie that `kill -0`
  reports alive) and renames its exit status into PREFIX.status. COMMAND's pid is in PREFIX.child before
  COMMAND opens the FIFOs, so it is complete once `open`'s two opens return: `open -c` and `close` rely on
  that (ext/DESIGN.md has the history). It does not exit before `open` has released the latch PREFIX.ack
  (`proc.latch.release`; lib/proc/DESIGN.md, "Latches"),
  after both its opens returned: its exit while `open` was still in its open of PREFIX.out (COMMAND
  failed at once) let bash 5 restart that open, which then waited for good (ext/DESIGN.md). A second
  shell beside it ends COMMAND when the script's pid is
  gone (checked every 2 s: nc and s_client keep a kept-alive connection open after their input ends,
  and the flags that would end them differ between netcats). On TERM it ends COMMAND and waits for it,
  so after `close` has waited for the supervisor no one holds the FIFOs. It execs `dash`: a zsh subshell
  that ends with `exit` would run the script's zshexit hooks.
- **No inherited connections** (2026-12): the supervisor and COMMAND, the watchdogs
  (`proc.watchdog.start`, `net.tls.handshakewatch`) and the background certificate check start with
  `io.fd.closefrom 3`. A background process gets a copy of every descriptor the shell has open, so a
  helper started while connection A was open held A's write end: closing A in the shell sent A's program
  no end of input until that helper ended (`close -d` always waited its full 0.2 s, and a reply that
  needs the half-close was lost), and in bash and zsh a socket stayed open after `net.tcp.close`. The
  one-request programs (nc in `exchange`, the client in `net.tls.ext`) live only for the call and are
  left alone.
- **The open order**: COMMAND opens `in` to read, then `out` to write, and each open waits for the other
  side, so `open` opens WFD on `in`, then RFD on `out` (`io.fd.open`: 3..9 in dash).
- **`-c`, the connect check** (net.tcp.open in sh): once both opens are done, a program that has already
  exited with a nonzero status (PREFIX.status, or the supervisor's own status when COMMAND is gone and the
  file not yet written) is a refusal and the open fails; a running program, or one that exited 0 (a
  connection the peer closed at once, whose data is still in the FIFO), is a connection. The opens return
  before a connector has tried its port, so in practice a refusal is told later (net.tcp.helper.refused,
  below): `-c` catches only a program that has already ended. Without `-c` a failed connect is a
  connection that gives nothing back, which a client sees when it reads (net.http.requests' `got=0`).
- **Closing.** COMMAND is killed by its pid (PREFIX.child) and the supervisor with TERM; if the TERM is
  lost (a caller that traps TERM passes its handler to the forked shell until it execs: the watchdogs'
  problem, below) the supervisor still ends, because its COMMAND has. Without `-d` the FIFOs are kept:
  a caller that hands out PREFIXes again (net.http.requests' slots) runs `mkfifo` once per slot.
  `-d` (net.tcp.close in sh) closes the write side first and gives COMMAND up to 0.2 s to finish by
  itself, so a server waiting for EOF writes its reply and a TLS close_notify gets through; then it ends
  it and removes PREFIX's files, and PREFIX itself when it is a directory (net.tcp.open's own, one per
  connection). Since 2026-12-09 the close returns the moment COMMAND ends: it waits for the supervisor
  (`proc.wait`; the supervisor ends with COMMAND, its latch having been released by the open) while a
  `proc.watchdog` TERMs COMMAND at 0.2 s. It polled PREFIX.status every 10 ms before, and still does from
  another subshell, where the supervisor is not its child. The bound stays for a COMMAND that does not end
  at its input's end (nc on a kept-alive connection); measured back to back, the new close is about 12%
  faster for one that does.
- **`alive`** is the supervisor's pid and "a read would block" (`io.fd.ready`): a peer that closed an idle
  connection, or sent what nobody asked for, makes it unusable. bash 3.2 and sh cannot tell the second.
- **Watchdogs are stopped with SIGKILL**, not TERM and a trap: a caller that traps TERM (the test harness
  does) hands its handler to the forked child until it execs `dash`, and a TERM that arrives in that moment
  is caught there and lost with the exec, so the watchdog would fire anyway and `stop`'s `wait` would
  block until it did (seen in dash and bash 3.2 under load). The sleep writes its own pid to
  FLAGFILE.sleep and goes on only while its watchdog lives, and `stop` kills it after waiting for the
  watchdog, so a stop at any moment leaves no sleep (ext/DESIGN.md). net.tls.handshakewatch, net.tls.ext and
  `proc.limit` work the same way.

**A refused connection can look like a connection, so the callers ask the helper.**  `net.tcp.helper.open -c`
decides the moment both FIFOs are open: a program that has exited with a nonzero status is a failed connect, one
still running is a connection (no delay since 2026-12-09; it waited a fixed 30 ms before, a
guess that cost every connect 30 ms and that a loaded machine outlasted anyway).  The connector opens the FIFOs
before it connects, so a refusal usually comes after: it shows up as a connection that gives nothing back, an
empty reply, or a ClientHello or CONNECT that cannot be written.  Nothing the connectors say marks a connection
made, so there is no event to wait for, and `net.tcp.helper.refused HANDLE` settles the question when a connection turns out dead: it reads the exit status the supervisor records in
`PREFIX.status`, and status 0 means the connector was refused. The question usually comes as the connector exits,
before the file is written: once the connector is gone it waits for the supervisor (`proc.wait`; it ends with the
connector's status) and marks it `PREFIX.waited`, so `close` and `alive` leave the reaped pid alone (since 2026-12-09).
While the connector still runs, or from a subshell whose child the supervisor is not, it looks again every 10 ms
for up to about 0.3 s, as it always did.  The callers
that report "failed to connect" use it: `net.http.requests` (a fresh connection that gave nothing back),
`net.tls` `session.dash` (the ClientHello and the ChangeCipherSpec writes) and `_proxyconnect` (before any byte of
the proxy's reply).  A numeric descriptor (bash, zsh) is not a helper handle and gets status 2.

## The sh connection handle

A dash descriptor cannot be both ends of a socket, so `open.dash` puts the `net.tcp.helper` handle
`RFD WFD HELPERPID PREFIX` in FDVAR: `RFD` reads the helper's stdout FIFO, `WFD` writes its stdin FIFO,
`HELPERPID` is the supervisor, and `PREFIX` is the last field (so it may contain spaces). The first
three fields are validated as numbers and the rest is the prefix; a plain numeric fd is also accepted,
so callers shared with other shells keep working. `__net_tcp_sh_parse`, `__net_tcp_sh_rfd` and
`__net_tcp_sh_wfd` are the internal helpers the `.dash` variants (send, sendfile, sendbytes, recv, capture,
close) and lib/net/tls's session.dash use to read it.

`open.dash` is net.tcp.tool's program run by `net.tcp.helper.open -c`, with PREFIX `DIR/c` in a directory
of the connection's own (`conn.XXXXXXXX`, mode 700, made with `mkdir` and retried when the name is
taken) inside the library's private one (`fs.file.tmpdir shlibs-tcp`, mode 700, removed at exit);
`close.dash` removes DIR. Before 2026-12 the files were PREFIX.in, .out, .err, .child and .status beside
a private directory, in `$TMPDIR` itself: on a shared /tmp another user could put a symlink where the
supervisor writes with `>`, and dash's `rand.rand` makes the names predictable. Or in PREFIX with
`-p PREFIX` (net.http.requests
passes a session's slot, so the PREFIX in the handle is the one its slot reuse reads; the other shells
accept `-p` and ignore it). It calls `net.tcp.tool -H`, so with the setting `auto` it prefers ncat, then socat, then nc, because GNU nc resets
the connection on stdin EOF and loses a server's last reply when net.tcp.close half-closes. `close.dash`
is `net.tcp.helper.close -d`, then the removal of its own DIR.
