<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/deprecated: retired libraries

Libraries that are no longer recommended live here, in the same subdirectory layout they had under
`lib/`:

| directory | public names | replacement | design |
|---|---|---|---|
| `math` | `math.*` | `m.*` | `lib/deprecated/math/DESIGN.md` |
| `data/float` | `data.float.*` | `m.*` (`m.dec` / `m.float`) | `lib/deprecated/data/float/DESIGN.md` |
| `net/http/client` | `net.http.client.*` | `net.http.requests.*` | `lib/deprecated/net/http/client/DESIGN.md` |
| `net/tls/fetch` | `net.tls.fetch` | `net.tls.open`, `exchange`, `verify`, `close` | `lib/net/tls/DESIGN.md` |
| `shlibs/setting`, `shlibs/settings`, `shlibs/get`, `shlibs/set`, `shlibs/reset` | `shlibs.setting`, `shlibs.settings`, `shlibs.get`, `shlibs.set`, `shlibs.reset` | `setting.define`, `setting.lib`, `setting.get`, `setting.set`, `setting.reset` (`lib/setting`) | `lib/shlibs/DESIGN.md` (Settings) |
| `shlibs/pwd`, `shlibs/realpath` | `shlibs.pwd`, `shlibs.realpath` | `fs.path.pwd`, `fs.path.realpath` (`lib/fs/path`) | `lib/fs/path/DESIGN.md` |
| `shlibs/isvarname` | `shlibs.isvarname` | `is.varname` (`lib/is`) | `lib/is/DESIGN.md` |
| `shlibs/compat`, `shlibs/compat.zsh` | `shlibs.compat` | `shell.compat` (`lib/shell`) | `lib/shell/DESIGN.md` |
| `shlibs/list` | `shlibs.list` | none (the `shlibs list` command) | `lib/shlibs/DESIGN.md` |
| `shlibs/register` | `shlibs.register` | none (a plain `alias NAME=MODULE`) | `lib/shlibs/DESIGN.md` |
| `shlibs/remove` | `shlibs.remove` | none (the `shlibs remove` command) | `lib/shlibs/DESIGN.md` |
| `shlibs/clean` | `shlibs.clean` | none (the `shlibs clean` command) | `lib/shlibs/DESIGN.md` |
| `shlibs/map` | `shlibs.map` | none (write `FN() { DEST "$@"; }`) | `lib/shlibs/DESIGN.md` |
| `shlibs/log` | `shlibs.log` | `log.debug` (`lib/log`) | `lib/log/DESIGN.md` |
| `token` | `token.bnf`, `token.ebnf`, `token.ebnfdump` | none | none (an untested BNF/EBNF lexer, bash 4.3+) |

There is deliberately no `deprecated.*` API. A deprecated library keeps its old name, function names
and imports: `shlibs.import math`, `shlibs.import math.round` and `shlibs.import data.float` still
work and make the old aliases. When the normal path under `lib/` is absent, `shlibs.import` falls back
to `lib/deprecated/<path>`; it never uses a deprecated file if a module of that name still exists.
`shlibs.install` treats a deprecated library as installed. Builds and installs leave them out: `install.sh` (and so
`mkinstaller.sh`) does not copy `lib/deprecated`, and `shlibs.export` does not bundle it (it reports an
import of a deprecated name), so the old names work only from a source tree.

`shlibs.import data` no longer imports `data.float`; callers that still need the old decimal math must
ask for `data.float` explicitly. New code should import `m` instead (lib/m/DESIGN.md). Likewise
`shlibs.import net.http` no longer imports `net.http.client`, nor `shlibs.import net.tls` its
`net.tls.fetch`: import them by name, or use `net.http.requests` (lib/net/http/requests/DESIGN.md). The old unit
tests stay at `test/unit/math`, `test/unit/data/float` and `test/unit/net/http/client` and `test/unit/net/tls/fetch.test.sh` and `test/unit/shlibs/setting.test.sh` and are still selected by their old names;
they are the reason these libraries remain in the tree. `test/run.sh` leaves them out unless it is
given `-D` (`test/run.sh -D math`); without it, a selector that matches only deprecated tests is an
error. It finds them the way the loader does: `test/unit/<path>` belongs to a deprecated library when
`lib/deprecated/<path>` exists and `lib/<path>` does not.

`shlibs.import shlibs` no longer imports the five settings functions; scripts import `setting` (or
`setting.define` and friends) instead. The deprecated functions keep a registry of their own, so a key
declared with `shlibs.setting` is invisible to `setting.get`, `setting.set`, `setting.reset` and
`setting.lib`, and the other way round. Nothing in `lib/` declares with `shlibs.setting` any more.

`shlibs.import shlibs` no longer imports `shlibs.pwd` and `shlibs.realpath` either; `shlibs.realpath` imports
`shlibs.pwd` itself. They have no unit tests. The loader does not use them.

`shlibs.isvarname` is the old name for `is.varname`; the deprecated module imports `is.varname` and
forwards to it. The loader and library code use `is.varname`.

`shlibs.import shlibs` no longer imports `shlibs.compat`; new code imports `shell.compat` (or `shell`)
instead. Both deprecated files, including the zsh variant, import `shell.compat` and forward to it. The
old test stays at `test/unit/shlibs/compat.test.sh`, and the new one at `test/unit/shell/compat.test.sh`.

`shlibs.import shlibs` no longer imports `shlibs.list`, `shlibs.remove`, `shlibs.clean`,
`shlibs.register`, `shlibs.map` or `shlibs.log`; importing any of them by name still makes the old alias. Their tests stay at
`test/unit/shlibs/{list,remove,clean,register}.test.sh`, and `test/unit/shlibs/sources.test.sh` imports
the three library-management names explicitly to check how sources behave. `shlibs.register` no longer
has the `hasmodule` import-order xfail: `shlibs.hasmodule` is part of the core import, before an explicit
`shlibs.register` import.

`shlibs.import shlibs` no longer imports `shlibs.log`, but imports `log.debug` first, replacing the
loader's minimal bootstrap writer of the same internal name. The deprecated module forwards to
`log.debug` and keeps the frame that the log's caller lookup skips, so old code still names its own
caller. Its test stays at `test/unit/shlibs/log.test.sh`; `test/unit/log/debug.test.sh` checks the
forwarding with an explicit import.

To retire another library: move its directory here without renaming its files or functions, remove it
from any parent `__init__`, update AGENTS.md and the library's DESIGN.md, and leave its tests in place.
The loader and `test/run.sh` need no per-library change. Do not add new callers to a library in this directory.
