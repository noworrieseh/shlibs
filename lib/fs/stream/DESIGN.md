<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/fs/stream: binary files read in chunks

A file read a piece at a time as **byte arrays** (lib/data/bytes), so a program can handle a file
larger than it wants to hold: hash it, count in it, copy it. `data.bytes.read` reads a whole file and is
meant for headers and small records; this reads any size in pieces of the caller's choosing, with memory
bounded by the piece. It is in lib/fs because it is about files (opening, a position, the end, a file that
changed); the bytes it returns are `data.bytes` arrays.

```sh
fs.stream.open h "$file" || return
while :; do
    fs.stream.read h 8192 chunk; rc=$?
    [ "$rc" -eq 0 ] || break              # 1: the end; 3: the file changed or went away
    ...                                    # chunk: a byte array of 1 to 8192 bytes
done
fs.stream.close h
[ "$rc" -eq 1 ] || return 1                 # not the end of the file: do not trust what was computed
```

(`while fs.stream.read ...; do` also works when a damaged file does not matter, but the status of a `while`
is that of its body, so the loop cannot tell the end of the file from status 3.)

| function | meaning | files |
|---|---|---|
| `fs.stream.open HANDLEVAR FILE` | a handle for the readable regular file FILE in HANDLEVAR; status 1 (handle empty) for a missing, unreadable, special or directory path | default |
| `fs.stream.read HANDLEVAR COUNT ARRAYVAR` | the next 1 to COUNT bytes into the byte array ARRAYVAR and move the handle on | default |
| `fs.stream.close HANDLEVAR` | empty the handle (a variant that holds a descriptor closes it) | default |

Status of `read`: 0 got bytes; 1 end of the file (the array is empty); 2 a usage error (a bad name or
COUNT, ARRAYVAR not a data.array, no valid handle); 3 the file can no longer be read or gave fewer bytes
than its size at `open` (truncated, removed). A 3 leaves the handle where it was. This is one more status
than the 0/1/2 rule of lib/fs allows for: an end of file and a damaged file must not look the same to a
loop that is computing a checksum.

## The handle

The handle is a variable holding the text `OFFSET SIZE PATH`: the position, the size the file had at
`open`, and its physical absolute path (`fs.path.realpath`: a symlink is followed, and a later `cd` or a
changed link does not matter). Callers must not parse it; variants may change it.

- **State lives in the caller's variable**, not in a global of the library, so any number of streams can be
  open and the library keeps nothing between calls (GUIDE.md section 4). Copying the variable makes a
  second reader at the same position.
- **Nothing is held open** in the default, so a caller that forgets `close` leaks nothing.
- **The size is what makes the end exact.** `read` never asks for bytes past it. Bytes appended after the
  `open` are not read; a file that shrank gives status 3.

## How the default reads

One `dd | od` per call, and `str.words` to make the array. When OFFSET is a multiple of COUNT (every chunk
loop) and COUNT is at most 1 MiB, `dd bs=COUNT skip=OFFSET/COUNT count=1 < FILE` seeks to the chunk and
`od -N N` takes the N bytes wanted from its output; otherwise `od -j OFFSET -N N < FILE`. That is one subshell and one process per chunk (the cost is in
`test_perf`), which is why chunks should be a few KB: at 8 KB the process is a small part of what any
per-byte work on the chunk costs. `od` is the one tool POSIX gives for bytes (`-j` and `-N` are POSIX), and
`data.bytes.read`, `fromstr` and `random` use it too. `fs.file.size` is not used on the symlink itself:
`fs.file.statfield` describes a symlink, not its target, so `open` takes the size of the resolved path.

**Measured (IO.md section 4.4):** GNU `od -j` seeks, BSD `od -j` (macOS) does not: it reads and discards,
1.1 s to reach 64 MB against 2.5 ms at offset 0, so the first default (`od -j` for every chunk) made a file
read in chunks quadratic on macOS (a 10 MB file in 8 KB chunks: about 6 GB read and thrown away). `dd
skip` seeks on both (3.2 ms at 64 MB, the same as at 0), so it reads every aligned chunk; `od -j` is left
for an offset that is not a multiple of COUNT, where `dd` would need `bs=1` (one system call per byte).
`od` here only reads `dd`'s output or the file itself, never a pipe someone else shares, so its read-ahead
(lib/io/DESIGN.md) does not matter.

## Not built yet

- **Variants without a process.** bash 4.1+ and zsh can read from an open descriptor (`io.fd.open`;
  bash `read -r -d '' -n N`, zsh `sysopen` and `sysread -s N`), which needs no `od`, no seeking and no
  size for the end. The handle would then hold the descriptor and a count of bytes left, and `close`
  would release it. dash has no way to read NUL bytes without a process, so it stays on `od`. Build them
  only after measuring that the process per chunk matters.
- **stdin and pipes.** The default seeks, so a stream is a regular file.

## Tests

`test/unit/fs/stream`, one file per function, all four shells: the chunk sizes against `od` of the whole
file, NULs and high bytes, the end and repeated reads at the end, an empty file, the handle as a cursor,
a relative path and `cd`, odd names, truncation and removal (status 3), growth (ignored), usage errors and
bad handles. The `test_perf` budgets are estimates until the first `run.sh -v`.

**Tool access:** the `dd` and `od` calls are `ext.bytes.read -j` (dd for an aligned offset, perl or python3 for any) with `ext.bytes.dump -j` (od) when none answers (lib/ext/DESIGN.md, "ext.bytes").
