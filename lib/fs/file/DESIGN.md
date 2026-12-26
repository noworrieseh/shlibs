<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/fs/file: file operations for scripts

Script-level operations on files and directories: reading and writing text, changing a file safely,
locking, cleaning up temporary files, listing directories and asking what a path is. They take output
variables and arrays (data.array.*) rather than printing for a pipeline, and follow the 0/1/2 status rule.

What is not here: commands in shell code (`cmd.cat`, `cmd.head`, `cmd.tail`, `cmd.grep`, `cmd.stat`,
`cmd.wc`, `cmd.mktemp`, `cmd.touch`, `cmd.which`: lib/cmd), path strings (lib/fs/path), and binary content
(`data.bytes.read` / `data.bytes.write`: lib/data/bytes). Shell variables cannot hold a NUL byte, so everything here is
for text.

## Functions

| function | meaning | processes |
|---|---|---|
| `fs.file.read FILE [OUTVAR]` | the whole text, trailing newlines kept (`$(<f)` drops them); `-` is stdin | none |
| `fs.file.lines FILE ARRAY` | the lines, without newlines, into ARRAY; a last line without a newline is kept | none |
| `fs.file.each FILE FUNC [ARG...]` | `FUNC ARG... LINE` for each line, streaming; FUNC may be a shlibs name (`str.trim`); a non-zero status stops the loop and is returned; FUNC keeps the caller's stdin (the file is on fd 9) | none |
| `fs.file.write FILE TEXT` | replace the contents with TEXT exactly (no newline added) | none |
| `fs.file.append FILE TEXT` | add TEXT at the end | none |
| `fs.file.writelines FILE ARRAY` | one element per line, each with a newline (`fs.file.lines` reads it back) | none |
| `fs.file.atomicwrite FILE TEXT` | temporary file in the same directory, then rename: a reader sees the old or the new file, never part; keeps the mode; follows a symlink | mv (+ stat, chmod for an existing file) |
| `fs.file.replace FILE OLD NEW [COUNTVAR]` | replace every literal OLD with NEW, written back atomically; the portable `sed -i` | as atomicwrite |
| `fs.file.ensureline FILE LINE` | add LINE unless a line equals it (idempotent setup) | none |
| `fs.file.backup FILE [OUTVAR]` | copy to `FILE.YYYYmmdd-HHMMSS.bak` (`.N.bak` if taken), mode and times kept | cp (+ the clock in sh) |
| `fs.file.lock LOCKDIR [TIMEOUT]` | take a mkdir lock holding `$$`; retry every 0.1 s for TIMEOUT seconds; break a stale lock | mkdir (+ sleep; ps for a held lock where /proc cannot be read) |
| `fs.file.unlock LOCKDIR` | release it, only if `$$` holds it | rm, rmdir |
| `fs.file.mktemp [-d] [-u] TEMPLATE [OUTVAR]` | a new file (`-d` directory) that no other process made first, mode 600 (700); the trailing X's of TEMPLATE become random letters and digits; a TEMPLATE with no `/` is made in `$TMPDIR` (else /tmp); `-u` only finds a free name. Status 1 when nothing could be made (missing or unwritable directory, 100 names taken), nothing printed. `cmd.mktemp` is a front end over it | a file: one subshell per try (umask 077, noclobber: O_EXCL); a directory: one mkdir through `ext.fs.mkdir`, `.zsh`: the `zf_mkdir` builtin, no process |
| `fs.file.tmpdir NAME VAR` | a private directory for this process (NAME.random in `$TMPDIR`, mode 700), made once and removed at exit; names inside it need not be random | `fs.file.mktemp -d` on the first call for NAME |
| `fs.file.copyout FILE` | the bytes of FILE on standard output, exactly (NULs included); the caller redirects (`>&"$fd"`, `>"$copy"`); `-` is standard input. Status 1 when FILE cannot be opened (missing, a directory, no permission) or the copy failed, nothing printed. What library code uses where a script would write `cat FILE` | `io.fd.open`, `io.fd.copyall`, `io.fd.close`: no process up to 4096 bytes in bash, none in zsh; `.dash` one `ext.fs.cat` on FILE itself, so it takes none of dash's descriptors 3 to 9 (a net.tcp connection in sh holds two) |
| `fs.file.cleanup PATH...` | removes the paths (`ext.fs.remove -r`) when the script exits; an earlier EXIT trap still runs | one subshell on the first call (bash, sh) |
| `fs.file.glob PATTERN ARRAY` | glob matches into ARRAY; no match is an empty array (nullglob in every shell) | none |
| `fs.file.list [-a] [-t f\|d\|l] DIR ARRAY` | entry names of DIR, sorted; `-a` dot names (first); `-t` regular files, directories or symlinks | none |
| `fs.file.find [-t f\|d\|l] [-n NAME] DIR ARRAY` | every path below DIR, recursively | one find |
| `fs.file.type PATH [OUTVAR]` | `link dir file fifo socket block char other missing` (a symlink is `link`, not followed) | none |
| `fs.file.isempty PATH` | a 0-byte file or a directory with no entries | none |
| `fs.file.isnewer A B` | A modified after B, or A exists and B does not | none |
| `fs.file.same A B` | same device and inode | none |
| `fs.file.statfield FIELD FILE [OUTVAR]` | one stat field by name, the same on every system: `size`, `mtime`, `atime`, `ctime`, `mode` (octal as chmod takes it: `4755`), `uid`, `gid`, `nlink`; a symlink is described itself (the old `cmd.stat -f FIELD`). `__fs_file_statall FILE [L]` fills `__fst_*` with every field (used by `cmd.bsdstat` and `cmd.gnustat`) | stat(1), BSD or GNU syntax found on first call; `.zsh`: `zstat`, no process |
| `fs.file.size FILE [OUTVAR]`, `fs.file.mtime ...`, `fs.file.mode ...` | one `fs.file.statfield` field (bytes, epoch seconds, octal permission bits as chmod takes them) | one stat (none in zsh) |
| `fs.file.setmtime FILE EPOCH` | set the modification and access times to EPOCH whole seconds (as wget does from Last-Modified) | `ext.fs.settimes`: one process |
| `fs.file.touch FILE...` | create missing files, empty; update the times of existing paths | `: >>` for new files, touch(1) for existing paths |
| `fs.file.hash ALGO FILE OUTARRAY` | the digest of FILE (a file, FIFO or device; `-` is standard input, which `io.fd.open` handles, so there is no stdin branch here) by the incremental hash `crypto.hash.ALGO` into OUTARRAY (a `data.array`, replaced), 8 KB at a time (memory: one chunk). Status 1 for a FILE that cannot be opened (missing, a directory, no permission, or `-` with stdin closed); 2 for the wrong arguments, an ALGO that is not lower-case letters and digits or whose `init`, `update` and `final` are not loaded, or a bad OUTARRAY; 3 when the reader reports the file failed mid-read (OUTARRAY unchanged). A file that shrinks or grows while it is read is not noticed | `io.fd.open`, `io.each io.fd.read` and the hash's three functions, called by name (data.array.map's rule); the caller imports them, since a computed import cannot be followed by `shlibs.export`. `io.fd.open` refuses a directory, so one is never hashed as an empty file; FIFOs and devices are read as `sha256sum` reads them (until 2026-12 they were refused with `[ -f ]`, which needed a branch for `-`). Pure shell, about 64 KB/s for sha256 in bash and 170 KB/s in zsh (the figures of the `fs.stream` version, not measured again). `io.each` ends with a read that finds the end, which `fs.stream` avoided by knowing the size: measured 5.5 ms in bash, 7.7 ms in dash and 0.2 ms in zsh, so a 100-byte file takes about 17 to 20 ms in bash, bash 3.2 and dash and 2 to 3 ms in zsh. Not in `fs.file`'s `__init__` |
| `fs.file.md5`, `fs.file.sha1`, `fs.file.sha256`, `fs.file.sha384` `FILE OUTARRAY` | `fs.file.hash` with the algorithm filled in: MD5 (16 bytes), SHA-1 (20), SHA-256 (32), SHA-384 (48); FILE as `fs.file.hash` (a file, FIFO or device, or `-`); statuses as `fs.file.hash` | each is a three-line file: `shlibs.import fs.file.hash` and the hash's `init`, `update` and `final`, then `SHLIBS_ALIAS='__fs_file_hash md5'` (the alias text carries the argument; a row of `__aliases__` could not, its NEEDS being one module). MD5 and SHA-1 are for old formats and checksums only, not security. Left out of `__init__`: importing a hash costs 5 ms in bash and 17 ms in dash, so `shlibs.import fs.file` does not pay it; import `fs.file.sha256` (or the one you need) itself |

Status: 0 done (or true); 1 missing or unreadable file, nothing matched, false, a lock not taken, a
write that failed; 2 a usage error (bad option, missing argument, bad variable or array name). Failures
print nothing: zsh prints a failed redirection's error even with `2>/dev/null`, so the writing functions
check `__fs_file_writable` (in `write`) first.

## Decisions

- **file or cmd.** A function that does what a command does, with that command's options, belongs in
  lib/cmd; these have no single command behind them (or wrap one with a different interface, like
  `fs.file.find`, which fills an array instead of printing). No library calls lib/cmd (lib/cmd/DESIGN.md),
  so what a library needs from a command lives here, and the `cmd.*` front end calls it: `cmd.mktemp` is
  options and messages over `fs.file.mktemp`; `fs.file.copyout` is the library's `cat FILE`. `cmd.touch` keeps the command's interface
  and refuses an existing file; `fs.file.touch` is the script-level create-and-update operation.
- **file digests.** One engine, `fs.file.hash ALGO`, composes `io.fd` and `io.each` with the incremental hashes;
  `md5`, `sha1`, `sha256` and `sha384` are aliases of it with the algorithm filled in. They are not commands:
  they take an existing byte array as OUTARRAY, so a failed open leaves it alone. MD5's little-endian
  length field is built inside `crypto.hash.md5.final`, not `md_pad`, so the file function needs no special
  case. Each name is imported on its own rather than by `fs.file`'s `__init__`. `cmd.shasum` and
  `cmd.md5sum` call these names. They read a file through a descriptor, so a file truncated while it is
  read is hashed as far as it went (the earlier `fs.stream` version returned 3): that was a decision, not
  an oversight.
- **touch** creates a missing file with `: >>` after its parent directory is checked (zsh prints a failed
  redirection's error even with `2>/dev/null`); a trailing `/` is refused for a missing path. A dangling
  symlink gets its target created. Shell code cannot set times, so existing paths, including directories,
  are passed to `ext.fs.touch`: that is the only process this function starts. Use `fs.file.setmtime` (whole
  seconds) or `ext.fs.settimes` (fractions, access and modification time separately, a link itself) when a
  specific time is needed.
- **Whole stat record, with nanoseconds.** `__fs_file_statns FILE [L]` (internal, for `cmd.bsdstat` and `cmd.gnustat`) fills
  `__fst_*` from one `ext.fs.file_info` record: the sixteen older fields and `__fst_atime_ns`, `__fst_mtime_ns`,
  `__fst_ctime_ns`, `__fst_btime_ns` (the nanoseconds within the second, 0 to 999999999). `__fs_file_statall` is the same
  everywhere except zsh, where it reads the fields with `zstat` and no process; `zstat` has no nanoseconds, so there
  the four `_ns` variables are empty and a caller that needs them calls `__fs_file_statns`, which costs one process.
- **Exact text.** `read` keeps trailing newlines and `write` adds none, so `fs.file.read f s; fs.file.write g
  "$s"` copies a text file exactly. `lines`/`writelines` are the line-oriented pair.
- **atomicwrite** creates its temporary name itself (`.NAME.<pid>.<rand>.tmp` beside FILE, made with
  noclobber so an existing file is never reused) instead of using `fs.file.mktemp`, because a
  new FILE must get the caller's umask, not mktemp's 600. An existing FILE's permission bits are copied
  with chmod; its owner is not (only root could). A symlink is resolved with `fs.path.realpath` so the link
  survives and its target is replaced.
- **atomicwrite and noclobber, without a subshell.** The temporary file is made in the current shell:
  `set -C`, then `true 2>/dev/null >TMP`, then the caller's setting is put back (read from `$-`). It
  must be `true`, not `:`: a failed redirection on a special builtin exits a POSIX shell (bash in POSIX
  mode does, even inside `{ }`), which is why this used to be `(set -C; : >TMP)`. TEXT is then written
  with `>|`, because the file already exists and the caller may have noclobber on (that write used
  to fail for such a caller).
- **replace** is literal on purpose: `sed -i` differs between BSD (`-i ''`) and GNU (`-i`), and its
  pattern needs escaping. `${s%%"$old"*}` and `${s#*"$old"}` find each occurrence; the quotes make it
  literal in every shell.
- **lock.** `mkdir` is the portable atomic test-and-set (`flock` is not on macOS). The holder's pid is
  stale when `proc.gone` says it has ended: no such process, or a zombie (ended, not yet waited for by its
  parent, which `kill -0` still finds and the old check took for a live holder), whoever owns it, so another
  user's lock is not broken. That is one look at /proc where it can be read, one `ps` elsewhere (before
  2026-12-09 a live holder cost only a `kill -0`). A lock with no pid file (its process died between mkdir
  and the write) is never broken.
  Breaking renames the directory away first, so two processes cannot both break it and take it.
- **cleanup.** bash and sh read the existing EXIT trap once with `$(trap)` and run it after the paths
  are removed. Only in the main shell: in a subshell bash lists the parent's EXIT trap though it is not
  active there, and chaining it would run it when the subshell exits (it removed the test harness's
  directory before this was fixed). zsh runs an EXIT trap set inside a function when the function
  returns, so `cleanup.zsh` uses the `zshexit` hook (add-zsh-hook). `/` and empty paths are refused.
- **glob and list** expand globs written in the code (or `${~1}`), never `ls`, so names with spaces or
  newlines stay whole. They turn globbing on for the call if the caller ran `set -f`, and put IFS back.
  `list` ignores bash's `dotglob`: dot names come only from `.[!.]*` and `..?*`.
- **find** uses `-print0` and `read -d ''` in bash and zsh; POSIX sh has no `read -d`, so the default
  reads `-print` lines and a name holding a newline is split there.

## Files (naming rule: see AGENTS.md)

| module | default | per-shell |
|---|---|---|
| `read` | read loop that adds the newlines back | `.bash` (`.zsh` sources it): one `read -r -d ''` |
| `lines` | read loop, `data.array.append` per line | `.bash` (4+): `mapfile -t` |
| `find` | `find -print` | `.bash` (`.zsh` sources it): `-print0`, process substitution |
| `glob`, `list`, `isempty` | globs in code | `.zsh`: `(N)`, `(D)` and type qualifiers (an unmatched zsh glob is an error) |
| `cleanup` | EXIT trap | `.zsh`: zshexit hook |
| all others | one file for every shell | — |

The zsh variants keep their working arrays in `data.array` form: `glob.zsh`, `list.zsh`,
`isempty.zsh` and `statfield.zsh` use `data.array.*` for declarations and reads; `cleanup.zsh` walks
the registered-path array with `data.array.length` and `data.array.get`. `statfield.zsh` must declare
the arrays that `zstat -A` writes into, and `isempty.zsh` the array that captures a glob, so those two
remain native arrays at the builtin boundary.

Temporaries in the default files use a per-function prefix (`__frd_`, `__fwl_`, `__faw_`, `__flk_` ...)
and are unset on return.

Tests: `test/unit/fs/file`. The `dash` target runs `/bin/dash` against the defaults and all of them pass.
`fs.file.cleanup` is tested by running a small script in a new shell of the kind under test, since
cleanup happens when that shell exits.
