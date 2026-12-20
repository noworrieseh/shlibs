<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/log: leveled messages to one or more loggers

| function | level | meant for |
|---|---|---|
| `log.error MESSAGE...` | 1 | something failed; the caller gives up or reports it |
| `log.warn MESSAGE...` | 2 | something is wrong but the caller carries on |
| `log.info MESSAGE...` | 3 | progress a user may want to see |
| `log.debug MESSAGE...` | 4 | what a library is doing; the loader and every `__init__` call it directly, and the deprecated `shlibs.log` forwards to it |
| `log.trace MESSAGE...` | 5 | finer than debug: per-iteration or per-byte detail |

Each call makes one line, `[TIMESTAMP ]LEVEL caller: MESSAGE` (`WARN __net_tls_fetch: ...`), and writes it
to every *logger* whose levels and rules enable it for the caller. The arguments are joined by spaces
and printed as they are: no option parsing (`-n`, `--` are text) and no backslash escapes (`printf %s`,
never `echo`, whose zsh version expands `\n`). Every function returns the caller's `$?`, printed or
not, so adding a log line never changes what a script does next.

| function | meaning |
|---|---|
| `log.loggers [OUTVAR]` | the loggers' names, space-separated, stderr first (`stderr trace audit`) |
| `log.target NAME [OUTVAR]` | NAME's target: `console`, `file:PATH`, `fd:N` (the argument decoded, spaces and all); 1 for an unknown NAME |
| `log.config NAME [OUTVAR]` | NAME's entries as given (`info net.tls=debug`); 1 for an unknown NAME |
| `log.add NAME TARGET [ENTRY...]` | add a logger; 1 if NAME exists, 2 for a bad name or entry or a target whose type is not registered |
| `log.remove NAME` | remove a logger; 1 for an unknown NAME or `stderr` (silence it with `log.configure stderr off`) |
| `log.configure NAME [ENTRY...]` | replace NAME's entries, stderr included; none means the default, warn |

| `log.types [OUTVAR]` | the registered logger types' labels (`console file fd`) |
| `log.register LABEL FUNCTION` | register a logger type (below); 2 for a bad LABEL or FUNCTION name |

All of them return 2 for a wrong argument count or a bad OUTVAR.

### Logger types

A logger is an instance of a *type*: a module with a writer function, registered under a label. A
target is `LABEL` or `LABEL:ARGUMENT`, and each line goes to `WRITER ARGUMENT LINE` (ARGUMENT decoded,
empty for a bare `LABEL`; LINE without its newline; status 0 when it was written).

| type | label | target | writes |
|---|---|---|---|
| `log.console` | `console` | `console` | to stderr. The default logger, `stderr`, is a console logger |
| `log.file` | `file` | `file:PATH` | appended to PATH, opened and closed for each line, so several processes and child scripts can share one file, and it can be moved or truncated under them. Never truncated: that is the script's job |
| `log.fd` | `fd` | `fd:N` | to descriptor N, which the script opened (`exec 9>>trace.log`): no open per line |

A new type (syslog, say) is a module that defines its writer and registers it:

```sh
__log_syslog() { logger -t "${1:-shlibs}" -- "$2"; }     # one process per line
log.register syslog __log_syslog                          # SHLIBS_LOG="@sys=syslog:myapp warn"
```

Each type function is also callable directly (`log.file /tmp/x.log "a line"`). Registering a label
again replaces its writer. A registration makes the next call parse `SHLIBS_LOG` again, so a logger
whose type was registered after `SHLIBS_LOG` was first read starts writing: until then its lines are
dropped and that is reported once, `WARN log: no logger type registered for logger sys (syslog:myapp)`.
`SHLIBS_LOG` is therefore parsed on the first log call, not when `_common` is sourced, so the built-in
types (which `_common` imports) are always registered first. ENTRY... may be given as several
arguments or as one (`log.add f fd:9 "info net=debug"`).

## SHLIBS_LOG

Everything is configured by one variable, `SHLIBS_LOG`: space-separated tokens.

```sh
SHLIBS_LOG=info                                          # the stderr logger at info
SHLIBS_LOG="warn net.tls=debug"                          # one library in detail
SHLIBS_LOG="data.array=warn data.array.map=trace"        # a library quiet, one function loud
SHLIBS_LOG="warn @trace=file:/tmp/shlibs.log trace crypto=info"
SHLIBS_LOG="off @dbg=fd:9 debug"                         # exec 9>dbg.log first
SHLIBS_LOG="@audit=file:/var/log/app.log info @stderr error net=warn"
SHLIBS_DEBUG=1 ./script                                  # the old switch: stderr at least debug
```

| token | meaning |
|---|---|
| `LEVEL` | the current logger's default: `off`, `error`, `warn`, `info`, `debug`, `trace` |
| `NAME=LEVEL` | a rule for a library or a function, in the current logger |
| `@NAME=TARGET` | define logger NAME of TARGET's type, and make it current |
| `@NAME` | make an already defined logger current again (`@stderr` returns to stderr) |

**Loggers.** Tokens before the first `@` belong to the `stderr` logger, so a `SHLIBS_LOG` without one
is just that logger's configuration. A logger's default is its last bare level, `warn` if it has none.
Defining a NAME again changes its target and keeps its entries; its entries may be spread over several
sections. Logger names are letters, digits and `_`, not starting with a digit; `stderr` is always
there and is always a console logger. Type labels are lower-case letters, digits and `_`. Loggers are kept in the order they are first defined.

**Targets** are `LABEL[:ARGUMENT]` (see "Logger types"). In `SHLIBS_LOG`, a space in the argument is
written `%20` and a `%` is `%25` (`log.add` does this); a tab or newline cannot be written. Whether the
label is registered is checked when a line is written, not when `SHLIBS_LOG` is parsed, since a type's
module may be imported later; `log.add` does check it.

A write that fails (a missing directory, a closed fd) is reported once, `WARN log: cannot write to
logger q (file:/no/such/x.log)`, until `SHLIBS_LOG` changes; the call still returns the caller's `$?`.

**Rules.** `NAME` is a library or a function, as in `shlibs.import`. If `lib/<name with / for .>` is a
directory (`data.array`, `net`, `crypto.x509`) the rule covers every function of that library and of
the libraries under it, its helpers (`__data_array_find`) and its `__init__`; otherwise it names one
function (`data.array.map`, `docopt.parse`), matched exactly. A name needs no file: a rule for a function
that does not exist yet is kept and matches nothing. Within a logger the most specific rule wins (the
longest name; of two rules for the same name the later), else the logger's default.

**SHLIBS_DEBUG** set and not `0` raises the *stderr* logger's default to at least `debug` (not to
`trace`); its rules still apply and other loggers are not affected. It is kept because the `shlibs`
script, the tests and habit already use it.

**Timestamps** are global, not per logger, and are a setting, not part of `SHLIBS_LOG`:

```sh
SHLIBS_LOG_TIMESTAMP='%Y-%m-%dT%H:%M:%S.%f' ./script      # from outside: the setting's default
setting.set log.timestamp '%H:%M:%S.%3f'                     # in a script
setting.set log.timestamp ''                                 # no timestamps (the default)
local SHLIBS_CFG_log_timestamp='%s'                         # one function
```

`log.timestamp` is declared as `setting.define log.timestamp "${SHLIBS_LOG_TIMESTAMP-}"`, so
`SHLIBS_LOG_TIMESTAMP` gives its default and an unset or empty one means no timestamp; a preset
`SHLIBS_CFG_log_timestamp` wins, as for any setting. The format is `time.stamp`'s (lib/time): strftime(3)
plus `%f` for microseconds and `%1f`-`%9f` for that many digits (`%3f`: milliseconds). The time is
taken once per line, so every logger gets the same text.

In bash 4.2+ and zsh no process is started for it: `time.stamp` uses `printf %()T` (with bash 5's
`EPOCHREALTIME` for the fraction; bash 4.2-4.4 give zeros) and `zsh/datetime`. Bash 3.2-4.1 and the sh
target have no other clock, so `time.stamp` runs `date` there: one process per stamped line, and the
fraction comes from the same process (`%N`, microseconds on macOS; zeros when only perl or python3 answered). `time.stamp` keeps
the formatted text of the current second, so a busy log pays for the local-time conversion (100-200 us
on macOS when `TZ` is unset) once a second, not once a line.

Both are loaded after the bootstrap: `lib/shlibs/__init__` imports `time.stamp` and declares the
setting (log is loaded before settings exist), and `lib/log/__init__` does the same (a no-op then).
Lines logged before that (the loader's first imports) have no timestamp; `__log_dispatch` reads
`${SHLIBS_CFG_log_timestamp-${SHLIBS_LOG_TIMESTAMP-}}` so the variable already counts until the setting
is declared. `__log_stamp` calls `__time_stamp` by its function name, once `command -v` has found it,
because `_common` is read before the `time.stamp` alias exists.

**Bad tokens** (an unknown level, a bad name, logger name or target label, `@NAME` for an undefined
logger, a target for `@stderr`) are reported on stderr when parsed, `WARN log: SHLIBS_LOG: unknown level
in "net.tls=loud" (ignored)`, and skipped; a bad section header skips that section's entries too. The
rest still applies. Everything is compared as strings, never in arithmetic (the old
`(( SHLIBS_DEBUG ))` ran command substitutions in a value like `a[$(cmd)]`), and `SHLIBS_LOG` is split
with `${x%% *}`, not word splitting, which zsh does not do.

**Rules need the caller's name**, which only the bash, zsh and ksh files can get: bash and zsh read the
call stack, and ksh93, which has none, has the caller name itself (see 'How a call decides'). Under the
`dash` target (dash and bash in POSIX mode; `SHLIBS_SHELL_INT=dash`) each logger applies only its default,
and lines have no caller, unless the emulated stack is on (`shlibs.stack.enable`, lib/shlibs/DESIGN.md, "The
emulated stack"): then `_common.dash` names the caller from it, and the rules apply to the wrapped library functions
and to the files the loader sources, not to a function that has no frame.

### Why the functions change SHLIBS_LOG instead of keeping loggers of their own

`log.add` appends `@NAME=TARGET ENTRY...` to `SHLIBS_LOG`; `log.remove` and `log.configure` write it
again from the parsed loggers (`__log_render`): stderr's entries, then each other logger's section, with the entries that were reported as bad left out. So:

- there is one parser and one cache, and the check that re-parses on a change covers everything;
- `local SHLIBS_LOG=$SHLIBS_LOG` in a function scopes a `log.add` made inside it;
- an exported `SHLIBS_LOG` takes the loggers into child processes;
- `log.loggers`, `log.target` and `log.config` read the parsed loggers, so what they report is what
  applies.

The cost: a script that assigns `SHLIBS_LOG` after `log.add` drops what it added, and `log.remove` /
`log.configure` normalize the text (a user's ordering and bad entries are not kept).

`SHLIBS_LOG` is a plain variable, not a setting (`setting.set`): it is a list of sections that no other
setting is, and it has to be readable before the settings exist (the bootstrap). It replaces the
`log.level` setting of this library's first version.

## How a call decides

`SHLIBS_LOG` is parsed into a cache (`_common` lists the variables): for each logger I, its name,
target (decoded and as written), default, rules as `PREFIX:KIND:LEVEL` entries (`__data_array:m:2`,
`__data_array_map:f:5`) and entries as written; and `__log_max`, the highest level of every default and
every rule of every logger. Every call compares `"$SHLIBS_LOG:$SHLIBS_DEBUG"` with the text the cache was
built from and parses again when they differ, so a change is seen on the next call.

1. `case $__log_max in [45]) ...`: a level no logger enables anywhere returns here. This is the common
   case (`log.debug` with no debugging asked for) and costs one `local` (the saved `$?`) and two `case`s,
   however many loggers there are.
2. Otherwise `__log_at` asks `__log_caller` for the caller: `FUNCNAME[3]` in bash, `funcstack[4]` in zsh (caller ->
   `__log_<level>` -> `__log_at` -> `__log_caller`), `__log_who` in ksh (below). Code outside a function (a library's `__init__`) is named by the file the loader is
   sourcing, `SHLIBS_MODULE_FILE` (relative to the library: `net/tls/__init__`), and matched as the library
   itself (`__net_tls`); a file sourced any other way is shown as the shell reports it and has no rules. Whether
   a rule names a library or a function is asked of `shlibs.exists`.
3. `__log_dispatch` asks each logger for its level for that caller (`__log_lvl_for`): the bash and zsh
   files cache it in `__log_c<gen>_<I><caller>`, set the first time that caller logs since the last
   parse (`__log_levelof` walks the rules); `__log_gen` counts parses, so a new `SHLIBS_LOG` starts a
   fresh cache and the old entries stay unread. A caller whose name cannot be part of a variable name
   (zsh's `(eval)`) is looked up every time.
4. The line is built (and stamped) once, at the first logger that wants it, and `__log_write` hands it
   to the writer of each logger that does (`__log_wr_<label>`).

Changing `SHLIBS_LOG` costs a parse (about 350-450 us for five loggers' worth of tokens) and leaves one
cache variable per caller and logger behind, so do not toggle it inside a hot loop: set it once, or make
the `local` in a function that runs a few times.

## Files

| file | shells | what |
|---|---|---|
| `error`, `warn`, `info`, `debug`, `trace` | all | step 1: the cache check and the `__log_max` `case`, then `__log_at LEVEL LABEL MESSAGE` |
| `_common` | sh (and sourced by the others) | `__log_parse`, `__log_sync`, `__log_levelof`, `__log_lvl_find`, `__log_dispatch`, `__log_write`, `__log_decode`, `__log_find`, `__log_complain` (the configuration warnings), `__log_stamp` (through `time.stamp`), `__log_at` (finds the caller through `__log_caller`, and makes a library file's rule key from `SHLIBS_MODULE_FILE`), and defaults of `__log_caller` (none: dash) and `__log_lvl_for` (no cache). Parses once when sourced |
| `_common.bash` | bash 3.2+ | sources `_common`, replaces `__log_caller` (`FUNCNAME`/`BASH_SOURCE`) and `__log_lvl_for` (cache through `${!var}` and `printf -v`) |
| `_common.dash` | the dash target | sources `_common`, replaces `__log_caller` with one that reads the innermost frame of `__shlibs_stack` (the emulated stack) when `__shlibs_stack_on` is set, and fails (no caller) when it is not |
| `_common.zsh` | zsh | the same with `funcstack`, `${(P)var}` and `typeset -g`; `noksharrays` because `shell.compat` code may call it with `ksh_arrays` on |
| `_common.ksh` | ksh93 | the same with `__log_who` (the caller's name, see below) and a cache through `eval` |
| `error.ksh`, `warn.ksh`, `info.ksh`, `debug.ksh`, `trace.ksh` | ksh93 | the default file, then `SHLIBS_ALIAS='__log_who=${.sh.fun-} __log_<level>'`: the alias that names the caller |
| `register` | all | `log.register` and the registry (`__log_typelist`, `__log_wr_<label>`), which `_common` reads; imports nothing |
| `console`, `file`, `fd` | all | the built-in types: each imports `register`, defines its writer and registers it; `_common` imports all three |
| `types` | all | `log.types` |
| `_config` | all | for the functions below: entry and target checks, `__log_encode` (`%25` and `%20` with `str.replaceall`), `__log_render`; logger names are checked with `is.varname` |
| `loggers`, `target`, `config`, `add`, `remove`, `configure` | all | the public functions; portable, since they only read the cache and write `SHLIBS_LOG` |

The level functions are the same in every shell: everything shell-specific is in `__log_caller`
and `__log_lvl_for` (and in `time.stamp`), which run only when a level is enabled somewhere.
ksh93's level files add only the alias that names the caller.

**ksh93 has no call stack**: `${.sh.fun}` is the running function and nothing above it. So the caller
names itself. `log.debug` is the alias `__log_who=${.sh.fun-} __log_debug` (`debug.ksh` sets it through
`SHLIBS_ALIAS`, which the loader gives to `alias`), and an alias is text, so `${.sh.fun-}` is read in the
caller, where `log.debug` is written. `__log_caller` reads `__log_who`, then unsets it: a prefix assignment on a
function call stays after the call in ksh93, and a call that did not come through the alias would otherwise
name the last caller. Details:

- The alias needs single quotes in the `.ksh` files; in double quotes `${.sh.fun}` is read when the file is
  sourced, and names the loader.
- `${.sh.fun-}`, not `${.sh.fun}`: at a script's top level it is unset, which `set -u` would refuse.
- A function with a `local` line runs as `NAME__sk` (the wrapper `shlibs.source` makes, lib/shlibs/DESIGN.md,
  'ksh'): `__log_caller` drops the suffix.
- A library file the loader is sourcing runs inside `__shlibs_krun`: it is named by `SHLIBS_MODULE_FILE`, as in
  bash. The top level of any other file has no caller.
- Aliases are read when code is parsed: a script's function defined above its `shlibs.import log` calls
  `__log_debug` with no name of its own (the loader's functions are read again when `log.debug` is imported,
  and name themselves as in bash).

The cache variables (`__log_src`, `__log_gen`, `__log_cnt`, `__log_max`,
`__log_name<I>`, `__log_tgt<I>`, `__log_raw<I>`, `__log_def<I>`, `__log_rul<I>`, `__log_ent<I>`,
`__log_typ<I>`, `__log_arg<I>`, `__log_bad<I>`, `__log_c*`, and the type registry) are the module's own state, like a constant table; no data passes between
callers through them. Internal helpers that take an OUTVAR use locals with their own prefix
(`__log_dr`, `__log_cr`): `__log_decode`'s first version wrote into its own `__log_x` instead of the
caller's.

`__log_warn` is `log.warn`'s function, so the configuration warnings go through `__log_complain`, which
always writes to stderr (a warning about a logger cannot go through the loggers).

**Loading.** `log.debug` is `lib/log/debug`. Before the library exists, the `shlibs` script defines a
minimal `__log_debug` of its own (a `DEBUG MESSAGE` line on stderr when `SHLIBS_DEBUG` is set and not
0) and lists it in `__shlibs_bootstrapped`; `shlibs/__init__` imports `log.debug` first thing, which
redefines `__log_debug` and drops it from the list. Functions the bootstrap sourced before that
already call `__log_debug` by name, so they pick up the real body. The loader's first few lines
(`Arg shlibs`, `Install shlibs`, `Entered`) are plain stderr lines that `SHLIBS_LOG` does not see, and
everything from there on goes through the loggers.

`lib/log` is loaded by ordinary imports from then on: `debug` (and each level) imports `_common`,
`_common` imports the built-in types `console`, `file` and `fd` (so `SHLIBS_LOG` can name them from the
first parse), and each type imports `register`, which keeps the registry and imports nothing. None of
them needs another core module, which is what lets `log.debug` be imported before them.

`lib/shlibs/log` is deprecated: `__shlibs_log() { log.debug "$@"; }` lives in
`lib/deprecated/shlibs/log` and is made only by an explicit `shlibs.import shlibs.log`. Its lines
name `__shlibs_log`, the wrapper, as the caller, not the code that called `shlibs.log`: nothing in the
library uses it, and `__log_caller` makes no exception for it. The wrapper costs one function call on the
silent path.

## Performance

M-series Mac, bash 5.3 and zsh 5.9, from `test/run.sh -v log` (ksh93u+, from `test/run.sh -s ksh -v log.debug`:
silent 14 us, silent with rules for other libraries 95 us, printed to stderr 160 us).  The caller is found in
`__log_caller`, called by one `__log_at` shared by every shell: that is a function call and a few locals on
the paths that are not silent, 10 to 15 us in each shell, and nothing on the silent path:

| call | bash | zsh |
|---|---|---|
| silent: no logger enables the level (every library's `log.debug`, normally), any number of loggers | 2-5 us | 5-7 us |
| silent: a rule enables the level for another library | 45-50 us | 50-70 us (the test's caller is `(eval)`: uncached) |
| printed to stderr | 80-110 us | 80-110 us |
| printed to a file | about 100 us more (open and close) | |
| `log.add` / `log.config` / `log.target` / `log.loggers` | 50-80 us | |
| `log.remove` / `log.configure` (re-render) | 90-140 us | |

A printed line costs about three times what it did with one built-in stderr logger (the logger loop,
`eval`s for the per-logger variables, the write function); silent calls, which are nearly all of them,
cost the same. Library hot paths do not log: today's `log.debug` calls are in the loader and the
`__init__` files. Budgets: 50 us silent, 250 us for the rest of the level functions, 500 us for the
functions that change `SHLIBS_LOG`, 2500 us for a parse.

## Tests

- `test/unit/log/<level>.test.sh` for each level: which levels print it, the `warn` default,
  `SHLIBS_DEBUG`, a change seen on the next call, status kept, stdout untouched.
- `debug.test.sh`: the caller's name, a library rule (not leaking to other libraries or to script
  functions), a function rule beating its library's, a rule that silences, a library rule covering its
  `__init__`, sh using only the default, bad entries, extra spaces, a message with `-n`, `\n`, `\t` and
  `%s` printed as is, unset variables under `set -u`, the deprecated `shlibs.log` forwarding to `log.debug`; the
  caller of a function with a `local` line (ksh93's `NAME__sk`), no caller named from an earlier call, and the
  top level under `set -u`. Stand-in functions named `__data_array_zz_t` play library code.
- `_common.test.sh`: loggers. A file logger's own levels, appending, `%20`/`%25` paths, an fd logger,
  one line to every logger, rules per logger, `@stderr`, `SHLIBS_DEBUG` affecting only stderr, the `log.timestamp` setting (on, empty, the same text to every logger, a `local`),
  bad sections, an unwritable target reported once; the parse's cost.
- `_common.test.sh` also: a logger of an unregistered type reported once and used once registered, the
  writer getting the decoded argument, the built-in types.
- `register`, `types`, `console`, `file`, `fd` `.test.sh`: registering, replacing, labels; each writer
  directly, quiet failures.
- `loggers`, `target`, `config`, `add`, `remove`, `configure` `.test.sh`: each function, its statuses,
  `local SHLIBS_LOG` scoping a `log.add`, and that a bad call leaves `SHLIBS_LOG` alone.

Every file has its `test_perf`. `test/unit/shlibs/log.test.sh` keeps checking the deprecated
`shlibs.log` itself; it imports that name explicitly and runs with `-D`.
The whole set runs under `dash` too; only the caller/rule tests, which need the caller's name, are
skipped there, as documented above.

## Not done yet

- `TLS_DEBUG` in lib/net/tls and lib/crypto/x509 predates this library; those messages could become
  `log.debug` or `log.trace`, and `SHLIBS_LOG=net.tls=debug` would replace it.
- A faster printed path for the common single-stderr-logger case, if printing ever gets hot.
