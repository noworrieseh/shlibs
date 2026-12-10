# lib/shell: facts about the shell, and shell behaviour a function changes and must put back

`shell.parent` tells a script which shell started it. `shell.option` saves and restores options a
function changes for a moment.

```sh
shlibs.import shell.option
shell.option.enable noglob
for f in /dev/fd/*; do ...; done
shell.option.done
```

| package | what | design |
|---|---|---|
| parent | `shell.parent [OUTVAR]`: the shell that started this process | this file |
| option | `shell.option.enable`, `shell.option.disable`, `shell.option.names`, `shell.option.state`, `shell.option.done`: a stack of shell options, and the options a shell has | `lib/shell/option/DESIGN.md` |
| retvar | `shell.retvar VAR VALUE [FLAG]`: assign VAR (validated name; status 2 if invalid), or print the value when VAR is empty; the helper every output-variable function uses. Default is POSIX; `.bash` uses `printf -v`, `.zsh` `typeset -g` | this file |

## parent

`shell.parent` reads the parent process's name: the executable path from `/proc/PID/exe` where it
exists (Linux), otherwise its command name (`ext.proc.comm`, which uses `ps`). It prints the name, or
stores it in OUTVAR; status 1 when the parent cannot be read, 2 for a bad OUTVAR. That answers which
shell started the script, which the script's own `$0` does not when it was started through a wrapper
or a symlink.
