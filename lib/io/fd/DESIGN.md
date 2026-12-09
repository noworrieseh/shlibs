<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/io/fd: file descriptors the shell picks

| function | meaning | files |
|---|---|---|
| `io.fd.open VAR r\|w FILE` | open FILE on a free descriptor, its number in VAR (writing needs an existing FILE: a FIFO; a directory is not opened for reading). FILE `-` is standard input (r, VAR 0) or output (w, VAR 1) | default: probe 10..255 with `eval`; `.bash` (4.1+), `.zsh` and `.ksh` `exec {var}<FILE`; `.sh` probe 3..9 in subshells |
| `io.fd.close FD` | close it; 0, 1 and 2 are left open (status 0) | default `eval "exec N>&-"`; `.bash`, `.zsh`, `.ksh` `exec {fd}>&-` |
| `io.fd.closefrom FD` | close every open descriptor from FD (3 or more) up, as closefrom(2): in a subshell about to exec or run on its own, so it holds none of the caller's connections | the names in `/dev/fd`, by a glob (no process); default (sh) 3..9 only; `.bash` any number; `.zsh` `exec {fd}>&-` above 9, `POSIX_BUILTINS` off; `.ksh` only the descriptors `io.fd.open` gave (below) |
| `io.fd.ready FD` | status 0 when a read would not block (data waiting, or the other end closed) | default: 1 (cannot tell; ksh too); `.bash` `read -t 0`; `.zsh` `zselect` |
| `io.fd.read`, `io.fd.readwords`, `io.fd.copy`, `io.fd.copyall` | the reads (lib/io/DESIGN.md) | |

Moved out of lib/net/http/requests (`_fd`) into lib/fs/fd, and from there into lib/io/fd (IO.md, stage 1;
no aliases for the old names). lib/net/http/requests uses them for the FIFOs of its helper connections and
for responses saved in a file; lib/net/tcp's helper connections use them too.

- **`-`** (2026-12): standard input and output are opened by io.fd.open and closed by io.fd.close like any
  other FILE, so no caller tests for `-` itself (fs.file.hash, cmd.curl, cmd.md5sum and cmd.shasum did).
  io.fd.open gives the shell's own 0 or 1 rather than a copy (`exec N<&0`): no descriptor is used up,
  which matters in dash's 3..9; io.fd.close leaves 0 to 2 open for that reason. Before giving 0 or 1 it
  tests that it is open, by copying it to 9 for one builtin (`true 2>/dev/null 9<&0`): `<&0` alone is no
  test, as bash and dash skip a copy onto the same descriptor. A file named `-` is opened as `./-`.
- **Directories** are refused for reading: open(2) allows it, but every read fails, and a caller such as
  fs.file.hash would otherwise take a directory for an empty file.
- **dash** accepts only descriptors 0 to 9 before `<` or `>`, and a failed redirection on a compound
  command exits the shell, so `open.sh` probes 3..9, each in a subshell.
- **bash before 4.1** has no `{var}` redirections and runs the portable default: a descriptor in a
  variable needs `eval` before `<` or `>`.
- **`closefrom`** (2026-12, for lib/net: a helper, watchdog or background check that inherited the
  caller's connections kept them open). zsh reads `exec 10>&-` as a command named 10, and the failed
  exec ends the subshell; it refuses to close its own descriptors with status 1, which `POSIX_BUILTINS`
  would turn into the end of the shell. dash cannot name a descriptor above 9 either, but has none of the
  script's there (its own are close-on-exec). The shell's own descriptors may be closed, so it is only
  for a subshell, never the main shell. About 1 ms in a subshell, nearly all of it the subshell.
- **ksh93** takes one digit before `<` or `>` too, and a failed `exec` redirection ends the script, so
  `open.ksh` and `close.ksh` use `exec {var}<` inside `{ command exec ...; } 2>/dev/null` (with the
  `2>/dev/null` on the `exec` itself the redirection would stay). The descriptors ksh opens that way are
  close-on-exec, and its own (the script being read, saved copies of 1 and 2) sit at 10 and above, where
  closing one breaks the shell and `[ -e /dev/fd/N ]` cannot be trusted. So `open.ksh` lists the
  descriptors it gives in `__io_fd_ksh_fds`, `close.ksh` takes them off, and `closefrom.ksh` closes only
  those at FD and up. A ksh `( ... )` is not a fork until something forces one, and closing there would
  close the caller's; `closefrom.ksh` forces it (`ulimit -t unlimited`) when `${.sh.subshell}` is not 0.
  `read -t 0` reads in ksh, so `ready` uses the default.
- `ready` cannot tell in bash 3.2, sh or ksh and says 1: a caller that reuses a kept connection must cope
  with a stale one (net.http.requests retries an idempotent request once).

Tests: `test/unit/io/fd`. The rest of lib/io is described in lib/io/DESIGN.md.
