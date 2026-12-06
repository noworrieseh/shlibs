<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/ext/tool: one library per external command

Every library here wraps one program outside the shell and gives it a shlibs API: `lib/ext/tool/date/` is
`ext.tool.date`, `lib/ext/tool/perl/` is `ext.tool.perl`, and so on.  The dots of a public name are the
directories below `lib/`, and the implementation function is `__ext_tool_TOOL_FUNC` (see
`lib/shlibs/DESIGN.md`).  Callers in `lib/` use a topic library in `lib/ext/` (`ext.time`, `ext.tcp`,
`ext.fs`, ...), never a name from here; `lib/ext/DESIGN.md` describes that layering, the settings that hold
tool orders, and `ext.try`/`ext.order`.  The one thing here that imports everything is `lib/ext/tool/__init__`:
`shlibs.import ext.tool` loads the whole namespace.

## Convention for a tool library

| name | meaning |
|---|---|
| `ext.tool.TOOL.avail` | status 0 when the tool is on `PATH`, else 1; prints nothing, starts no process (`command -v`) |
| `ext.tool.TOOL.QUESTION [ARGS] [OUTVAR]` | the same semantic name and arguments in every tool library that can answer it; an `__aliases__` row may point to a private `_file` that owns the tool syntax |

`avail` only looks the command up; it does not run it.  So `avail` can be true for a tool that does
not work (the macOS `/usr/bin/python3` stub without the Command Line Tools), and a topic library must
treat a failing `FUNC` as "this tool cannot answer".

Every `FUNC` returns status 0 on success, 1 when the tool is missing, fails or prints something that
is not the expected value (OUTVAR is then set empty, and nothing is printed), and 2 for a bad argument or
OUTVAR name.  OUTVAR is optional; without it the value is printed.  A public name asks a question, never
for a tool flag or keyword; only a file whose name starts with `_` knows the tool's own syntax.

Every library has an `__init__` (the loader sources that name) that imports its functions;
`test/unit/ext/init.test.sh` checks that it lists every public function file.  Internal helpers that other
modules import and that a whole-library import need not load are not in it (`openssl.probe`, `openssl.args`,
`openssl.add`, `gnutls.args`, `gnutls.add`, `sysctl.cpus`); the topic helpers `ext.bytes.opts` and
`ext.bytes.copyrun` live in `lib/ext/bytes/`, with the topics.

## The tools

| library | what it answers |
|---|---|
| `ext.tool.awk`, `ext.tool.expr`, `ext.tool.sed`, `ext.tool.tr` | text questions: regex match, string compare, groups, substitution, case, tag splitting |
| `ext.tool.sort` | sort a stream |
| `ext.tool.date`, `ext.tool.perl`, `ext.tool.python3` | time questions, system facts, files, bytes, process facts, text and the TLS/TCP relays |
| `ext.tool.getconf`, `ext.tool.nproc`, `ext.tool.sysctl`, `ext.tool.procfs`, `ext.tool.uname`, `ext.tool.id` | system facts |
| `ext.tool.bsdstat`, `ext.tool.gnustat` | file facts (each flavour of `stat`) |
| `ext.tool.cat`, `ext.tool.chmod`, `ext.tool.cp`, `ext.tool.mkdir`, `ext.tool.mkfifo`, `ext.tool.mv`, `ext.tool.readlink`, `ext.tool.rm`, `ext.tool.rmdir`, `ext.tool.touch` | file operations |
| `ext.tool.od`, `ext.tool.hexdump`, `ext.tool.dd` | bytes as decimal numbers, one read(2), random bytes |
| `ext.tool.nc`, `ext.tool.ncat`, `ext.tool.socat` | TCP connectors and relays |
| `ext.tool.openssl`, `ext.tool.gnutls` | TLS clients (option logic and the once-per-shell probe) |
| `ext.tool.dmidecode`, `ext.tool.ioreg`, `ext.tool.kenv`, `ext.tool.sysfs`, `ext.tool.system_profiler` | DMI/system-information providers |
| `ext.tool.ps`, `ext.tool.sleep`, `ext.tool.sh` | process facts, sleeping and the two exec watchdogs |

`ext.tool.python` is an earlier, unfinished directory (`now_sec`, `now_millis`, unused); `ext.tool.python3`
replaced it and it has no `__init__`.

## Tests

`test/unit/ext/tool/<tool>/<function>.test.sh` holds one file per tool function (real behaviour, `avail`,
status 1 when the tool is missing or declines, status 2 with no process started, and `test_perf`).  Stub
programs go in `$TEST_DIR/bin` with `PATH` pointing there; the agreement tests in `test/unit/ext/{fs,sys,proc,text}`
compare the providers of a topic question.  `test/run.sh ext.tool.date`, `test/run.sh ext.tool` select them.

## Gotchas and decisions

- The default order of providers is by measured cost, cheapest first, among providers that agree on the
  answer; it lives in a setting of the topic, not here (see `lib/ext/DESIGN.md`).
- Some tools are not always usable even when `avail` passes (a stub `python3`, a `stat` of the wrong
  flavour).  Such a library returns 1 and the topic asks the next one.
- Every file is the portable default (no extension); nothing here needs a per-shell variant.
