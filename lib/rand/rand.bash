# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# rand.rand [OUTVAR]   bash: $RANDOM.  bash reseeds $RANDOM in each subshell, so x=$(rand.rand) varies too.
__rand_rand() {
    shell.retvar "$1" "$RANDOM"
}
