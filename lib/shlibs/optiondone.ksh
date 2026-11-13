
__shlibs_optiondone() {
    typeset __idx=$(( ${#__SHLIBS_OPT_STACK[@]} - 1 ))
    (( __idx >= 0 )) || return 1

    eval "${__SHLIBS_OPT_STACK[$__idx]}"
    unset "__SHLIBS_OPT_STACK[$__idx]"
}

