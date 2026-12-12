# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# rand.rand [OUTVAR]   zsh: $RANDOM.
#
# zsh does not reseed $RANDOM in a subshell, and reading it there does not advance the parent's state, so
# x=$(rand.rand) would print the same number on every call.  The first call in each subshell reseeds from the
# inherited state xor the subshell's own pid ($sysparams[pid], zsh/system), so sibling subshells differ.
# Without zsh/system the pid is empty, no reseed happens, and print mode repeats (use OUTVAR).
zmodload -F zsh/system p:sysparams 2>/dev/null

__rand_rand() {
    if (( ZSH_SUBSHELL )) && [[ "$__rand_rand_pid" != "${sysparams[pid]}" ]]; then
        __rand_rand_pid=${sysparams[pid]}
        RANDOM=$(( ((RANDOM << 15) | RANDOM) ^ __rand_rand_pid ))
    fi
    shell.retvar "$1" "$RANDOM"
}
