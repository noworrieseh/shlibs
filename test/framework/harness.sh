# Runs one test file in the shell that executes this script.
#   <shell> test/framework/harness.sh TESTFILE        (cwd = repository root)
#
# A test file starts with header lines naming what to import, then defines
# functions called test_*; optional setup / teardown run around each test:
#
#   # import: array
#   test_set_get() { array.declare T; array.set T k v; array.get T k r; assert_eq v "$r"; }
#
# Imports happen before the file is read, because shlibs functions are aliases
# and an alias only exists for code defined after the import.
# Output is a line protocol for run.sh:  "@@ STATUS name", detail lines, "@@ END".

TEST_FILE=$1
TEST_ROOT=$(pwd)
: "${TEST_SHELL:=unknown}"

TEST_TMP=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-test.XXXXXX")
trap 'rm -rf "$TEST_TMP"' EXIT

. ./test/framework/compat.sh
. ./shlibs

sed -n 's/^# *import: *//p' "$TEST_FILE" > "$TEST_TMP/imports"
while IFS= read -r __t_mod; do
    [ -n "$__t_mod" ] && shlibs.import "$__t_mod"
done < "$TEST_TMP/imports"

. ./test/framework/assert.sh
. "$TEST_FILE"

printf '@@ INFO %s %s\n' "$TEST_SHELL" "${SHLIBS_SHELL_VERSION:-?}"

__t_exec() {
    __t_dir="$TEST_TMP/$1"
    mkdir -p "$__t_dir"
    (
        cd "$__t_dir" || exit 1
        TEST_DIR=$__t_dir
        __T_FAILS=0 __T_MSGS='' __T_SKIP='' __T_XFAIL=''
        if __t_is_function setup; then setup; fi
        "$1"
        if __t_is_function teardown; then teardown; fi
        if [ -n "$__T_SKIP" ]; then
            __st=SKIP; __why=$__T_SKIP
        elif [ "$__T_FAILS" -gt 0 ]; then
            if [ -n "$__T_XFAIL" ]; then __st=XFAIL; __why=$__T_XFAIL; else __st=FAIL; __why=; fi
        else
            if [ -n "$__T_XFAIL" ]; then __st=XPASS; __why=$__T_XFAIL; else __st=PASS; __why=; fi
        fi
        printf '%s\n' "$__st" > "$__t_dir/.status"
        { [ -n "$__why" ] && printf '  %s\n' "$__why"; printf '%s' "$__T_MSGS"; } > "$__t_dir/.detail"
    ) > "$__t_dir/.stdout" 2> "$__t_dir/.stderr"

    if [ -f "$__t_dir/.status" ]; then
        __st=$(cat "$__t_dir/.status")
        printf '@@ %s %s\n' "$__st" "$1"
        cat "$__t_dir/.detail"
        if [ "$__st" = FAIL ]; then
            for __f in stdout stderr; do
                if [ -s "$__t_dir/.$__f" ]; then
                    printf '  [%s]\n' "$__f"; head -n 8 "$__t_dir/.$__f" | sed 's/^/    /'
                fi
            done
        fi
    elif [ -f "$__t_dir/.xfail" ]; then
        printf '@@ XFAIL %s\n  %s\n  - the test crashed its shell (expected)\n' "$1" "$(cat "$__t_dir/.xfail")"
    else
        printf '@@ FAIL %s\n  test did not finish (exited early or crashed)\n' "$1"
        head -n 8 "$__t_dir/.stderr" 2>/dev/null | sed 's/^/    /'
    fi
}

for __t_name in $(__t_functions test_); do
    __t_exec "$__t_name"
done
printf '@@ END\n'
