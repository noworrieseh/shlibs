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
| name | `shell.name [OUTVAR]`: `bash` (any version), `zsh` or `sh`: the loader's name for the shell | this file |
| version | `shell.version [OUTVAR]`: `$BASH_VERSION` or `$ZSH_VERSION`, as the shlibs script recorded it; dash has no version variable, so it stores an empty string and returns 1 | this file |
| isbash, iszsh, isbash3 | status 0 when `SHLIBS_SHELL` is bash (POSIX mode included) / zsh; bash older than 4.3, the versions whose `.bash` files hand over to the default (also /bin/sh on macOS: bash 3.2) | this file |
| isinteractive, islogin | status 0 for an interactive shell (`i` in `$-`); for a login shell: bash's `login_shell` when `shopt` exists, zsh's `[[ -o login ]]` (`islogin.zsh`), or `$0` starting with `-` (dash has no `shopt`, so it uses only `$0`) | this file |
| parent | `shell.parent [OUTVAR]`: the shell that started this process | this file |
| option | `shell.option.enable`, `shell.option.disable`, `shell.option.names`, `shell.option.state`, `shell.option.done`: a stack of shell options, and the options a shell has | `lib/shell/option/DESIGN.md` |
| retvar | `shell.retvar VAR VALUE [FLAG]`: assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` | this file |

## Tests

`test/unit/shell` has one file per module. `shell.islogin` starts a login shell of the kind under test, except under
`sh`, where dash cannot report one; `shell.version` expects status 1 there. `shell.isbash3` used to test only
`BASH_VERSINFO[0] == 3`, which said no for bash 4.0 to 4.2; it tests bash older than 4.3 from `BASH_VERSION`, so
the default file has no array syntax.

## parent

`shell.parent` reads the parent process's name: the executable path from `/proc/PID/exe` where it
exists (Linux), otherwise its command name (`ext.proc.comm`, which uses `ps`). It prints the name, or
stores it in OUTVAR; status 1 when the parent cannot be read, 2 for a bad OUTVAR. That answers which
shell started the script, which the script's own `$0` does not when it was started through a wrapper
or a symlink.
