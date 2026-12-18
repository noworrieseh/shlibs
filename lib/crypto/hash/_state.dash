# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See _state.  sh: the text check only (the default's is not POSIX sh as a file: its loader uses
# arrays); crypto.hash._stream splits the words into positional parameters and checks the counts.

# __crypto_hash_state_text TEXT   status 0 when TEXT has the characters of a state (see _state).
__crypto_hash_state_text() {
    case $1 in ''|*[!0123456789\ ]*|' '*|*' '|*'  '*) return 2 ;; esac
    case " $1" in *' 0'[0123456789]*) return 2 ;; esac
    return 0
}
