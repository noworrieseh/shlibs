<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/setting: module settings

A setting is a default a module's functions use, which a script can change once instead of passing an
option on every call. A module declares it with `setting.define` when its file is sourced; scripts read,
change, reset and list settings with the other functions.

| function | meaning |
|---|---|
| `setting.define KEY DEFAULT [DESCRIPTION]` | declare a setting (modules call this; a script rarely does). Status 0; 2 for a bad KEY or argument count |
| `setting.get KEY [OUTVAR]` | the current value, printed or into OUTVAR. Status 1 for an undeclared KEY (OUTVAR emptied), 2 for a bad KEY or OUTVAR |
| `setting.set KEY VALUE` | change the value. Status 1 for an undeclared KEY, 2 for a bad KEY or argument count |
| `setting.reset KEY` | back to the declared default. Status 1 for an undeclared KEY, 2 for a bad KEY or argument count |
| `setting.lib [LIB]` | list the declared settings, one `KEY=VALUE  # DESCRIPTION [default: DEFAULT]` line each, in declaration order; with LIB only that library and its sub-libraries (`net` includes `net.http.*`). Printed only. Status 1 when none, 2 for more than one argument |

## KEY and the variable

KEY is `LIB.NAME`: letters, digits, `_` and dots, at least one dot, no empty part. The value is the plain
variable `SHLIBS_CFG_<KEY with dots as _>` (`docopt.var` is `SHLIBS_CFG_docopt_var`). A module reads it with
an ordinary expansion, `${SHLIBS_CFG_docopt_var:-DOCOPT}`, so a read costs nothing, and a function can
change it for its own calls with `local SHLIBS_CFG_docopt_var=ARGS`. `setting.get` and `setting.set` see and
change that local, like any assignment.

A value the variable already has when `setting.define` runs (set before the import, or exported by a
parent process) is kept, including an empty one; otherwise it gets DEFAULT. Declaring a KEY again changes
nothing, so every module file of a library can declare the settings it uses. `setting.reset` always goes
back to DEFAULT, not to a kept value.

Values are only ever copied, never passed to `eval`; every KEY is checked before it reaches `eval`. A
module checks a value where it uses it, because a `local` can hold anything.

Known limit: dots become underscores and `_` is allowed in a KEY, so `a.b_c` and `a_b.c` (or `a.b.c`) name
the same variable and the same default. Pick LIB and NAME so that does not happen.

## Files

| module | |
|---|---|
| `_common` | `__setting_cfgname` (KEY check and variable suffix, in `__setting_cfg_n` of the caller), `__setting_cfgknown`, and the registry `__setting_cfg_keys` (the KEYs, each followed by a space). The default and description of a KEY are `__setting_cfgdef_<suffix>` and `__setting_cfgdoc_<suffix>` |
| `define`, `get`, `set`, `reset`, `lib` | one function each, one file for every shell; each imports `setting._common` |

The registry is the one piece of module state, by design: a declaration has to outlive the call that made
it. `setting.lib` walks it with parameter expansion, because zsh does not split an unquoted variable.

Replaces `shlibs.setting`, `shlibs.settings`, `shlibs.get`, `shlibs.set` and `shlibs.reset`.

Tests: `test/unit/setting` (one file per function, each with `test_perf`).
