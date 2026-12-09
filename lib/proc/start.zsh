# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.start for zsh: the default, with a __proc_start_run that drops the script's zshexit hooks first (a subshell that
# calls `exit` runs them: fs.file.cleanup's would remove the script's temporary directory) and tells a function or builtin
# from an external command by zsh's own tables, without a $(...).
shlibs.base

__proc_child_init() {
    unfunction zshexit 2>/dev/null
    zshexit_functions=()
}

__proc_start_run() {
    __proc_child_init
    if (( ${+functions[$1]} || ${+builtins[$1]} )); then
        "$@"
    else
        exec "$@"
    fi
}
