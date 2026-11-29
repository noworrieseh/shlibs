
# See _state.  sh: the check only; the callers split the words into positional parameters.

# __crypto_hash_md5_state TEXT   status 0 when TEXT is an MD5 state (see md5): only digits and single
# spaces, no leading zeros; the count of words is checked by the callers once they are split.
__crypto_hash_md5_state() {
    case $1 in ''|*[!0123456789\ ]*|' '*|*' '|*'  '*) return 2 ;; esac
    case " $1" in *' 0'[0123456789]*) return 2 ;; esac
    return 0
}
