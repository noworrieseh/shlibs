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
| `token` | `token.bnf`, `token.ebnf`, `token.ebnfdump` | none | none (an untested BNF/EBNF lexer, bash 4.3+) |

There is deliberately no `deprecated.*` API. A deprecated library keeps its old name, function names
and imports: `shlibs.import math`, `shlibs.import math.round` and `shlibs.import data.float` still
work and make the old aliases. When the normal path under `lib/` is absent, `shlibs.import` falls back
to `lib/deprecated/<path>`; it never uses a deprecated file if a module of that name still exists.
`shlibs.install` treats a deprecated library as installed. `shlibs.export` carries those files under
`deprecated/...`, and a bundle's `shlibs.import` applies the same fallback, so a bundle made for an old
caller still runs.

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

To retire another library: move its directory here without renaming its files or functions, remove it
from any parent `__init__`, update AGENTS.md and the library's DESIGN.md, and leave its tests in place.
The loader and `test/run.sh` need no per-library change. Do not add new callers to a library in this directory.
