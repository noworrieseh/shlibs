# Assertions for shlibs tests.  Sourced by harness.sh after shlibs is loaded.
# A test passes when it finishes with no failed assertion.
#
#   assert_eq EXPECTED ACTUAL [MSG]       strings equal
#   assert_ne UNEXPECTED ACTUAL [MSG]
#   assert_empty VALUE [MSG]              / assert_nonempty VALUE [MSG]
#   assert_contains HAYSTACK NEEDLE [MSG]
#   assert_match VALUE ERE [MSG]          extended regex (via grep -E)
#   assert_ok 'cmd string' [MSG]          command exits 0
#   assert_fails 'cmd string' [MSG]       command exits non-zero
#   assert_rc N 'cmd string' [MSG]        command exits with N
#   assert_out EXPECTED 'cmd string'      stdout equals EXPECTED (trailing newlines ignored)
#   assert_file PATH / assert_no_file PATH
#   fail MSG                              record a failure
#
#   run_allow_missing 'cmd'   like run, but exit 127 (command not found) is not a failure
#   run 'cmd string'     run in the current shell (so aliases expand and variables
#                        it sets are kept); sets OUT (exact stdout), OUTL (stdout
#                        without trailing newlines), ERR (stderr) and RC
#   skip_on "SHELLS" REASON   returns 0 and marks the test skipped on those shells:
#                             skip_on "zsh bash3" "needs namerefs" && return 0
#   xfail_on "SHELLS" REASON  expected failure on those shells (reported, not an error;
#                             reported as XPASS if it unexpectedly passes)
#   fixture NAME CONTENT      create $TEST_DIR/NAME and print its path
# Variables: TEST_SHELL (bash, bash3, zsh, ...), TEST_SHELL_CMD (path of that shell,
# for tests that run a script with it), TEST_DIR (per-test scratch dir,
# also the working directory), TEST_ROOT (repository root).

__t_nl='
'

__t_fail() {
    __T_FAILS=$((__T_FAILS + 1))
    __T_MSGS="${__T_MSGS}  - $1${__t_nl}"
}

fail() { __t_fail "$1"; }

assert_eq() {
    [ "$1" = "$2" ] && return 0
    __t_fail "${3:+$3: }expected [$1] got [$2]"
}

assert_ne() {
    [ "$1" != "$2" ] && return 0
    __t_fail "${3:+$3: }expected a value other than [$1]"
}

assert_empty() {
    [ -z "$1" ] && return 0
    __t_fail "${2:+$2: }expected empty, got [$1]"
}

assert_nonempty() {
    [ -n "$1" ] && return 0
    __t_fail "${2:+$2: }expected a non-empty value"
}

assert_contains() {
    case "$1" in *"$2"*) return 0 ;; esac
    __t_fail "${3:+$3: }[$1] does not contain [$2]"
}

assert_match() {
    printf '%s' "$1" | grep -Eq -- "$2" && return 0
    __t_fail "${3:+$3: }[$1] does not match /$2/"
}

run() {
    __r_out="$TEST_DIR/.run.out"
    __r_err="$TEST_DIR/.run.err"
    eval "$1" >"$__r_out" 2>"$__r_err"
    RC=$?
    OUT=$(cat "$__r_out"; printf x); OUT=${OUT%x}
    ERR=$(cat "$__r_err"; printf x); ERR=${ERR%x}
    OUTL=$OUT
    while [ "${OUTL%"$__t_nl"}" != "$OUTL" ]; do OUTL=${OUTL%"$__t_nl"}; done
    # a missing command is almost always a broken alias or import: fail loudly
    # unless the test says it is expecting that (run_allow_missing)
    if [ "$RC" -eq 127 ] && [ -z "${__t_allow_missing:-}" ]; then
        case "$ERR" in *"not found"*) __t_fail "command not found: $1" ;; esac
    fi
    return 0
}

run_allow_missing() {
    __t_allow_missing=1
    run "$1"
    __t_allow_missing=
}

assert_ok() {
    run "$1"
    [ "$RC" -eq 0 ] && return 0
    __t_fail "${2:+$2: }'$1' exited $RC, expected 0"
}

assert_fails() {
    run "$1"
    [ "$RC" -ne 0 ] && [ "$RC" -ne 127 ] && return 0
    __t_fail "${2:+$2: }'$1' exited $RC, expected a failure status"
}

assert_rc() {
    run "$2"
    [ "$RC" -eq "$1" ] && return 0
    __t_fail "${3:+$3: }'$2' exited $RC, expected $1"
}

assert_out() {
    run "$2"
    [ "$OUTL" = "$1" ] && return 0
    __t_fail "${3:+$3: }'$2' printed [$OUTL], expected [$1]"
}

assert_file()    { [ -e "$1" ] && return 0; __t_fail "file does not exist: $1"; }
assert_no_file() { [ ! -e "$1" ] && return 0; __t_fail "file should not exist: $1"; }

__t_shell_in() {
    case " $1 " in
        *" $TEST_SHELL "*|*" all "*) return 0 ;;
    esac
    return 1
}

skip_on() {
    __t_shell_in "$1" || return 1
    __T_SKIP=$2
    return 0
}

xfail_on() {
    if __t_shell_in "$1"; then
        __T_XFAIL=$2
        # also recorded in a file, so a test that kills its shell is still an XFAIL
        printf '%s' "$2" > "$TEST_DIR/.xfail"
    fi
    return 0
}

fixture() {
    printf '%s' "$2" > "$TEST_DIR/$1"
    printf '%s\n' "$TEST_DIR/$1"
}
