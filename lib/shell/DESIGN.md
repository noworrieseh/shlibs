# lib/shell: facts about the shell, and shell behaviour a function changes and must put back

`shell.name` and `shell.version` say which shell is running, `shell.isbash`, `shell.isbash3`, `shell.iszsh`,
`shell.isinteractive` and `shell.islogin` test it, and `shell.parent` tells a script which shell started it.
`shell.option` saves and restores options a
function changes for a moment.

```sh
shlibs.import shell.option
shell.option.enable noglob
for f in /dev/fd/*; do ...; done
shell.option.done
```

| package | what | design |
|---|---|---|
| name | `shell.name [OUTVAR]`: `bash` (any version), `zsh` or `dash`: the loader's name for the shell | this file |
| bashbefore | `shell.bashbefore MAJOR [MINOR]`: status 0 when the running shell is bash older than MAJOR.MINOR (1 otherwise, and outside bash): the guard `.bash` files use to hand an old bash the portable default (`if shell.bashbefore 4 3; then return 1; fi`) | this file |
| compat | `shell.compat CMD [ARG...]`: run CMD with bash-style semantics (arrays 0-based, unquoted expansions word-split, a repeated `local` silent), restoring the caller's options afterwards; the old name is `shlibs.compat` (`lib/deprecated/shlibs`) | this file |
| version | `shell.version [OUTVAR]`: `$BASH_VERSION` or `$ZSH_VERSION`, as the shlibs script recorded it; dash has no version variable, so it stores an empty string and returns 1 | this file |
| isbash, iszsh, isbash3 | status 0 when `SHLIBS_SHELL` is bash (POSIX mode included) / zsh; bash older than 4.3, the versions whose `.bash` files hand over to the default (also /bin/sh on macOS: bash 3.2) | this file |
| isinteractive, islogin | status 0 for an interactive shell (`i` in `$-`); for a login shell: bash's `login_shell` when `shopt` exists, zsh's `[[ -o login ]]` (`islogin.zsh`), or `$0` starting with `-` (dash has no `shopt`, so it uses only `$0`) | this file |
| parent | `shell.parent [OUTVAR]`: the shell that started this process | this file |
| option | `shell.option.enable`, `shell.option.disable`, `shell.option.names`, `shell.option.state`, `shell.option.done`: a stack of shell options, and the options a shell has | `lib/shell/option/DESIGN.md` |
| addpath | `shell.addpath DIR`: put DIR at the front of `PATH`, moving it there if already listed (`fs.pathlist.prepend PATH DIR`); status 2 unless given exactly one non-empty DIR | this file |
| retvar | `shell.retvar VAR VALUE [FLAG]`: assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` | this file |

## `shell.compat`

`compat` (default) is `"$@"`. `compat.zsh` does `emulate -L zsh; setopt ksh_arrays sh_word_split
typeset_silent` and then `"$@"`, so code written for bash (0-based arrays, `for x in $str`, a repeated
`local`) runs unchanged in zsh, with the caller's options restored on return. Functions that such code
calls (`data.map.*`, `data.array.*`, `str.*`) must also work under those options; the zsh implementations use
`setopt localoptions noksharrays` wherever they expand arrays. Under `dash` the default is also a plain
call: there are no native arrays to emulate, so the native-array tests in `compat.test.sh` are skipped
there; the portable `data.array.*` calls work as in every other shell. `shlibs.compat` is the deprecated
name and forwards here (`lib/deprecated/shlibs/compat`).

## Tests

`test/unit/shell` has one file per module. `shell.islogin` starts a login shell of the kind under test, except under
`dash`, where dash cannot report one; `shell.version` expects status 1 there. `shell.isbash3` used to test only
`BASH_VERSINFO[0] == 3`, which said no for bash 4.0 to 4.2; it tests bash older than 4.3 from `BASH_VERSION`, so
the default file has no array syntax.

## parent

`shell.parent` reads the parent process's name: the executable path from `/proc/PID/exe` where it
exists (Linux), otherwise its command name (`ext.proc.comm`, which uses `ps`). It prints the name, or
stores it in OUTVAR; status 1 when the parent cannot be read, 2 for a bad OUTVAR. That answers which
shell started the script, which the script's own `$0` does not when it was started through a wrapper
or a symlink.
