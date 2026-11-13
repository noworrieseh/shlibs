# lib/path: path strings

All are pure string functions: they do not touch the filesystem and do not run a process.

| function | meaning |
|---|---|
| `path.abspath PATH [OUTVAR]` | make PATH absolute against `$PWD` and normalise `.` and `..` lexically (symlinks are not resolved) |
| `path.basename [-s SUFFIX] [-v VAR] PATH` | the last component; trailing slashes ignored; `-s` strips a suffix |
| `path.dirname [-v VAR] PATH` | everything before the last component (`a/b/` gives `a`; trailing slashes are ignored) |
| `path.trimslash PATH [OUTVAR]` | remove trailing slashes, but leave `/` alone |

## Files (naming rule: see AGENTS.md)

Default (no extension) is the portable version, with `__`-prefixed globals unset on return. `.bash` uses
`local` and, for `abspath`, extended globs (`optionuse extglob`); `.zsh` uses `local` and zsh's own
expansions. `path/__init__` imports `trimslash` first, because `basename` and `dirname` call its alias and an
alias must exist before the function that uses it is defined.

## Known bug (marked `xfail_on` in test/unit/path)

On bash 3, `path.trimslash` returns 0 for an invalid output variable name instead of 2.

Tests: `test/unit/path`.
