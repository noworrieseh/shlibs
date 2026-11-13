
# env.rand [OUTVAR]   bash: $RANDOM.  bash reseeds $RANDOM in each subshell, so x=$(env.rand) varies too.
__env_rand() {
    shlibs.retvar "$1" "$RANDOM"
}
