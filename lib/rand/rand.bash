
# rand.rand [OUTVAR]   bash: $RANDOM.  bash reseeds $RANDOM in each subshell, so x=$(rand.rand) varies too.
__rand_rand() {
    shlibs.retvar "$1" "$RANDOM"
}
