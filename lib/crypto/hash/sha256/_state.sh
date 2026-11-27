
# See _state.  sh: the check only; the callers split the words into positional parameters.

# __crypto_hash_sha256_state TEXT   status 0 when TEXT is a SHA-256 state (see sha256): only digits and
# single spaces, no leading zeros; the count of words is checked by the callers once they are split.
__crypto_hash_sha256_state() {
    case $1 in ''|*[!0123456789\ ]*|' '*|*' '|*'  '*) return 2 ;; esac
    case " $1" in *' 0'[0123456789]*) return 2 ;; esac
    return 0
}
