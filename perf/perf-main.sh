# Workload for the lib/array benchmark.  Not run directly: it is sourced by
# perf-<shell>.sh so every shell executes exactly the same code, the same way
# test-main.sh is shared by test-<shell>.sh.  Run from the repository root.
#
#   perf-<shell>.sh SCENARIO [N [K]]
#
# SCENARIO  what to time (see below)
# N         base iteration count (some scenarios scale it, see "cnt=")
# K         number of keys in the array under test
#
# Prints:  INFO <shell> <version>
#          RESULT ok|FAIL|NA OPS <iterations performed>
# The driver (perf.sh) times the whole process, so every scenario also runs with
# N=0 to measure start-up + setup, which is then subtracted.
#
# Scenarios
#   noop                  load shlibs + array only (start-up cost)
#   floor                 empty loop: loop + key computation overhead
#   fork                  v=$(echo x): cost of one command substitution
#   native_{set,get,delset,keys}   shell's own associative array (bash 4+, zsh)
#   lib_{set,get,delset,keys}      public API:  array.set OPT k v
#   impl_{set,get}                 the per-shell function called directly
#   inst_{set,get}                 instance aliases:  OPT.set k v
# *_get scenarios capture the result with $(...) because lib/array returns
# values on stdout; that is how callers have to use it today.

SCEN=${1:-noop}
N=${2:-1000}
K=${3:-50}

. ./shlibs
shlibs.import array
echo "INFO ${SHLIBS_SHELL_INT:-?} ${SHLIBS_SHELL_VERSION:-?}"

fail() { echo "RESULT FAIL OPS 0 ($*)"; exit 1; }

# run_loop COUNT BODY: run BODY COUNT times with $k cycling through k0..k<K-1>.
# eval'd as one string so aliases created at run time (OPT.set ...) are seen.
run_loop() {
    _cnt=$1
    _body=$2
    eval 'i=0; while [ "$i" -lt "$_cnt" ]; do k=k$((i % K)); '"$_body"'; i=$((i+1)); done'
}

need_native() {
    case "$SHLIBS_SHELL_INT" in
        bash|zsh) . ./perf/perf-native.sh ;;
        *) echo "RESULT NA OPS 0"; exit 0 ;;
    esac
}

lib_preload() {
    i=0
    while [ "$i" -lt "$K" ]; do
        array.set OPT "k$i" val
        i=$((i+1))
    done
}

lib_check() {
    #[ "$(array.get OPT k0)" = val ] || return 1
    c=$(array.keys OPT | wc -w | tr -d ' ')
    [ "$c" = "$K" ]
}

cnt=0
case $SCEN in
    noop) ;;
    floor) cnt=$((N * 100)); run_loop "$cnt" ':' ;;
    fork)  cnt=$N;           run_loop "$cnt" 'v=$(echo x)' ;;

    native_set|native_get|native_delset|native_keys|native_values)
        need_native
        native_setup
        cnt=$((N * 100))
        case $SCEN in
            native_set)    body='A[$k]=val' ;;
            native_get)    body='v=${A[$k]}' ;;
            native_delset) body='unset "A[$k]"; A[$k]=val' ;;
            native_keys)   body=$NATIVE_KEYS_BODY ;;
            native_values) body='v=${(v)A}' ;;
        esac
        run_loop "$cnt" "$body"
        native_check || fail "native array state wrong"
        ;;

    lib_*|impl_*|inst_*)
        array.declare OPT
        lib_preload
        IMPL_SET=__array_${SHLIBS_SHELL_INT}_set
        IMPL_GET=__array_${SHLIBS_SHELL_INT}_get
        case $SCEN in
            lib_set)    cnt=$((N * 5)); body='array.set OPT "$k" val' ;;
            #lib_get)    cnt=$N;         body='__array_get OPT "$k" RESULT' ;;
            lib_get)    cnt=$N;         body='array.get OPT "$k" RESULT' ;;
            #lib_get)    cnt=$N;         body='v=$(array.get OPT "$k")' ;;
            lib_delset) cnt=$((N * 5)); body='array.delete OPT "$k"; array.set OPT "$k" val' ;;
            lib_values)   cnt=$N;         body='array.values OPT RESULT' ;;
            lib_keys)   cnt=$N;         body='array.keys OPT RESULT' ;;
            #lib_keys)   cnt=$N;         body='array.keys OPT RESULT' ;;
            #lib_keys)   cnt=$N;         body='array.keys OPT >/dev/null' ;;
            impl_set)   cnt=$((N * 5)); body='$IMPL_SET OPT "$k" val' ;;
            impl_get)   cnt=$N;         body='$IMPL_GET OPT "$k" RESULT' ;;
            #impl_get)   cnt=$N;         body='$IMPL_GET OPT "$k" RESULT' ;;
            #impl_get)   cnt=$N;         body='v=$($IMPL_GET OPT "$k")' ;;
            inst_set)   cnt=$((N * 5)); body='OPT.set "$k" val' ;;
            inst_get)   cnt=$N;         body='OPT.get "$k" RESULT' ;;
            #inst_get)   cnt=$N;         body='v=$(OPT.get "$k")' ;;
            *) fail "unknown scenario $SCEN" ;;
        esac
        run_loop "$cnt" "$body"
        lib_check || fail "lib/array state wrong after run"
        ;;

    *) fail "unknown scenario $SCEN" ;;
esac

echo "RESULT ok OPS $cnt"
exit 0
