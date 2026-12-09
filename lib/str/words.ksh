# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See words.  ksh93 arrays are native (lib/data/array/DESIGN.md): split with a local IFS of white space and
# globbing off, then NAME made new and given the words in one assignment (none: it stays an empty array;
# NAME=() would be a compound variable in ksh93).
__str_words() {
    data.array.isarray "$2" || return 2
    local IFS=$' \t\n' __str_words_name=$2 __str_words_noglob=1
    case $- in *f*) ;; *) __str_words_noglob=0; set -f ;; esac
    set -- $1
    [ "$__str_words_noglob" = 1 ] || set +f
    unset "$__str_words_name"
    typeset -a "$__str_words_name"
    (( $# == 0 )) || eval "$__str_words_name=(\"\$@\")"
}
