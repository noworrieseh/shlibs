<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/io: how bytes move

Status: `io.fd` (open, close, ready, read, readwords, copy) and `io.each` are built (IO.md stages 1 to 3); their users are `net.tcp.recv` and `recvfile`, `fs.stream`, `fs.file.hash` (and so `fs.file.md5`, `.sha1`, `.sha256`, `.sha384`, `cmd.shasum` and `cmd.md5sum`), `cmd.curl` and the TLS session's streaming (stages 4 to 6). The plan, the reasons and the migration are in IO.md
at the top of the tree; the figures behind every number here are in IO.md section 4.4 (macOS) and come
from `test/run.sh -b io` (test/bench/io.bench.sh). This file is what the code must follow.

`io` is descriptors and chunked reads. It does not know about paths (`fs`), connections (`net`) or what
the bytes mean (`data.bytes`, `crypto`). `fs` and `net` import `io`; `io` imports only `data.*`,
`shlibs`, and lib/ext for the tools it starts (`ext.bytes.read`, `ext.bytes.copy`, `ext.fs.cat`).

| function | meaning |
|---|---|
| `io.fd.open`, `io.fd.close`, `io.fd.ready` | moved from `fs.fd`; `io.fd.open` has an `rw` mode (2026-12) for a FIFO end that must not wait (fd/DESIGN.md, "FIFOs") |
| `io.fd.read FD COUNT ARRAYVAR` | up to COUNT bytes from the descriptor FD into the byte array ARRAYVAR |
| `io.fd.readwords FD COUNT OUTVAR [GOTVAR]` | the same read as text, the byte values one space apart on one line (what `io.fd.read` puts in the array), and how many came; for sh code that takes bytes as words, and for `net.tcp.recv`, which assigns its array only when every byte came |
| `io.fd.copy FD COUNT [GOTVAR]` | up to COUNT bytes from FD to standard output, raw; the caller redirects (`>>"$file"`); GOTVAR gets the number copied, so a caller that needs all COUNT can tell (`net.tcp.recvfile`) |
| `io.fd.copyall FD` | everything left on FD to standard output, raw, until the source ends; reads ahead (no COUNT), so only for a source that is finished with afterwards: a connection read until it closes, a whole file (`fs.file.copyout`). Status 0 at the end, 2 usage, 3 the source or output failed |
| `io.each READER HANDLE COUNT CALLBACK [ARG...]` | call `READER HANDLE COUNT chunk`, then `CALLBACK ARG... chunk`, until the reader ends |

## Contract

| rule | decision |
|---|---|
| Read | Up to COUNT bytes, blocking until COUNT or the end. A file gives fewer only at its end, a pipe or socket only when it closes. Exact reads are a wrapper's job (`net.tcp.recv`). |
| Array | ARRAYVAR must already be a `data.array` (`data.array.isarray`; status 2 otherwise). `io.fd.read` always replaces it, and leaves it empty at the end. |
| Status | 0 at least one byte; 1 end of data, array empty; 2 usage; 3 the source failed or changed. `io.each`: 0 at a clean end, 3 when the reader returned 3, 2 usage, 4 when the callback returned non-zero (the loop stops). |
| Never read ahead | (Every function but `io.fd.copyall`, which reads to the end.) A read from a pipe, FIFO or socket takes at most COUNT bytes from the descriptor: `read -n`/`read -k` in the shell, or `dd bs=COUNT count=1` in a loop until COUNT or the end (one `dd` may return short). `od` never reads the source descriptor: macOS `od -N 10` took all 100 bytes of a pipe. |
| Regular files | `dd bs=COUNT skip=OFF/COUNT count=1 < FILE \| od` when OFF is a multiple of COUNT, `od -j OFF -N COUNT` only otherwise. BSD `od -j` reads and discards (1.1 s to reach 64 MB); `dd skip` seeks (3 ms anywhere). |
| Size policy | At or below T the shell's builtin, above T `dd \| od`. T is a constant in each shell's file: **256 in `readwords.bash`** (bash 3.2 and 5), **16384 in `readwords.zsh`**; the default (sh) always uses `dd`. `io.fd.copy` keeps `recvfile`'s own switch: 4096 in `copy.bash` (no conversion to numbers, about 1.3 us a byte), none in `copy.zsh`. `io.fd.copyall`: in bash the first 4096 bytes through `io.fd.copy`, then one `ext.fs.cat` for the rest (the cat costs about 2.2 ms; 4096 bytes from a file 0.44 ms in bash 5.3, 2.3 ms in 3.2, and from a pipe about 0.3 us a byte); in zsh `io.fd.copy` in 64 KB steps, no process; in sh one `ext.fs.cat`. In bash the builtin costs 148 us at 5 bytes and 2.6 s at 16 KB, against about 3 ms and 10 ms for `dd \| od`. |
| NUL bytes | Data like any other byte. bash's `read -d ''` stops at a NUL, so `readwords.bash` and `copy.bash` count it and read on. |
| Exact wrappers | `net.tcp.recv` (all COUNT into an array, which is left untouched on a short read) and `net.tcp.recvfile` (all COUNT appended to a file) are one default each over `io.fd.readwords` and `io.fd.copy`. `recv` assigns its array with one `str.words` only when the count is right: copying a 16 KB `data.array` costs 5 to 11 s under dash, 190 ms in bash 3.2. |
| Locale | `LC_ALL=C` for every byte read. |
| Deadlines | None in `io`: reads block. A `net` watchdog kills the helper, which closes the descriptor, so `io` sees the end (status 1); `net` tells a timeout from a close by the watchdog's flag file. |
| Names | Every local is prefixed `__io_` (AGENTS.md), so a caller's ARRAYVAR, HANDLE or ARG may have any name, `chunk` included. No globals. |
| Callbacks | READER and CALLBACK are function names, called as `data.array.map` calls them (`__data_array_map_func`): a dotted public name `a.b.c` as `__a_b_c`, any other name as it is. Aliases do not expand from a variable. |
| Argument order | The output name comes last (`CALLBACK ARG... CHUNKVAR`), so `crypto.hash.sha256.update STATEVAR CHUNKVAR` is a callback with ARG = the state. |

## Per-shell strategy for `io.fd.readwords` (and so `io.fd.read`)

| shell | COUNT <= T | COUNT > T |
|---|---|---|
| bash 3.2 and later (`readwords.bash`, T = 256) | `read -r -d '' -n COUNT -u FD`, NUL-safe, characters to numbers with `__data_bytes_codes` (data.bytes._common) | `dd bs=COUNT count=1 <&FD \| od` in a loop until COUNT or the end |
| zsh (`readwords.zsh`, T = 16384) | `read -k`, one printf for the conversion | the same `dd \| od` loop |
| sh, and the default | the `dd \| od` loop (from `net/tcp/recv.dash`) | the same |

Under dash the conversion, not the read, dominates: `str.words` into a `data.array` costs about 46 ms at
4 KB and 400 ms at 16 KB whichever reader is used (IO.md section 11).

## Chunk sizes

| use | size | reason |
|---|---|---|
| hash feed | 8192 | a multiple of 64 and 128, so only the last chunk leaves a carry |
| TLS | 16384 | the record size |
| sh | at most 8192 | `set -- $chunk` and `data.array` costs grow with the count |

## Tests

The pipe-boundary tests are in test/unit/net/tcp/recv.test.sh (FIFO, no python3): two records read back
as 5, N, 5, M with the writer fast and slow, the same through `net.tcp.recvfile`, and a line, exact
bytes and a line on one descriptor. `io.fd.read` gets the same tests when it exists, plus those in
IO.md section 9. Re-run `test/run.sh -b io` after changing `recv`, `io.fd.read` or `str.words`, and
update T here if the crossover moves.

**Tool access:** the `dd` and `od` calls are in `ext.bytes.read` and `ext.bytes.copy` (lib/ext/DESIGN.md, "ext.bytes"; dd, perl or python3 underneath); `test/unit/ext/external_tools.test.sh` fails when a file outside lib/ext starts any external command.
