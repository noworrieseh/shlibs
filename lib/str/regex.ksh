# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See regex.  ksh93: [[ =~ ]] with no process, the groups in ${.sh.match[@]}.  A regex that does not
# compile also gives 1 there, silently: after a failed match regex.match tells the two apart (it asks
# once per regex, and remembers).
shlibs.import regex.match shell.retvar

__str_regex() {
    if [[ $1 =~ $2 ]]; then
        shell.retvar "$3" "${.sh.match[1]-}"
        return
    fi
    regex.match '' "$2"
    (( $? < 2 )) || return 2
    [[ -z $3 ]] || shell.retvar "$3" '' || return 2
    return 1
}
