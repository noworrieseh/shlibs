# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See count.  bash (3.2 on) and zsh: remove every SUB in one expansion and divide the characters
# removed by the length of SUB.  ${s//"SUB"} removes the leftmost, non-overlapping occurrences, which
# is what count counts; SUB is quoted, so it is literal text.
__str_count() {
    local __str_count_s
    [ $# -ge 2 ] || return 2
    if [ -z "$2" ]; then
        shell.retvar "$3" "$((${#1} + 1))"
        return
    fi
    __str_count_s=${1//"$2"}
    shell.retvar "$3" "$(( (${#1} - ${#__str_count_s}) / ${#2} ))"
}
