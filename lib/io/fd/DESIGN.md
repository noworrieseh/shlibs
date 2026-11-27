# lib/io/fd: file descriptors the shell picks

| function | meaning | files |
|---|---|---|
| `io.fd.open VAR r\|w FILE` | open FILE on a free descriptor, its number in VAR (writing needs an existing FILE: a FIFO) | default: probe 10..255 with `eval`; `.bash` (4.1+) and `.zsh` `exec {var}<FILE`; `.sh` probe 3..9 in subshells |
| `io.fd.close FD` | close it | default `eval "exec N>&-"`; `.bash`, `.zsh` `exec {fd}>&-` |
| `io.fd.ready FD` | status 0 when a read would not block (data waiting, or the other end closed) | default: 1 (cannot tell); `.bash` `read -t 0`; `.zsh` `zselect` |

Moved out of lib/net/http/requests (`_fd`) into lib/fs/fd, and from there into lib/io/fd (IO.md, stage 1;
no aliases for the old names). lib/net/http/requests uses them for the FIFOs of its helper connections and
for responses saved in a file; lib/net/tcp's helper connections use them too.

- **dash** accepts only descriptors 0 to 9 before `<` or `>`, and a failed redirection on a compound
  command exits the shell, so `open.sh` probes 3..9, each in a subshell.
- **bash before 4.1** has no `{var}` redirections and runs the portable default: a descriptor in a
  variable needs `eval` before `<` or `>`.
- `ready` cannot tell in bash 3.2 or sh and says 1: a caller that reuses a kept connection must cope
  with a stale one (net.http.requests retries an idempotent request once).

Tests: `test/unit/io/fd`. The rest of lib/io is described in lib/io/DESIGN.md.
