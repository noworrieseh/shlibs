# Tests the POSIX sh emulation of lib/array (lib/array/ (the files with no extension)).
# Plain POSIX sh only, so any POSIX shell can run it:   <shell> test/posix/array.sh
# Run from the repository root (or set ARRAY_TEST_ROOT).  shlibs itself does not load in dash
# or ksh yet, so this sources the .sh files directly.

ROOT=${ARRAY_TEST_ROOT:-.}
. "$ROOT/lib/shlibs/retvar"
for f in declare undeclare clear length get set push pop unshift shift join reverse rmdups randelement sort; do
    . "$ROOT/lib/array/$f"
done

PASS=0 FAIL=0
check() {   # check LABEL EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
        printf 'FAIL %s: expected [%s] got [%s]\n' "$1" "$2" "$3"
    fi
}
rc() { "$@" >/dev/null 2>&1; echo $?; }       # rc COMMAND...  prints the exit status
contents() {                                   # contents NAME: the elements, each followed by |
    __c_out=
    __array_length "$1" __c_n
    __c_i=0
    while [ "$__c_i" -lt "$__c_n" ]; do
        __array_get "$1" "$__c_i" __c_v
        __c_out=$__c_out$__c_v'|'
        __c_i=$((__c_i + 1))
    done
    printf '%s' "$__c_out"
}

# ---- declare / length / get --------------------------------------------------------
__array_declare A x 'b c' ''
__array_length A n;                 check "length" 3 "$n"
check "contents"                    "x|b c||" "$(contents A)"
__array_get A 1 v;                  check "get 1" "b c" "$v"
__array_get A -1 v;                 check "get -1 (an empty element)" "" "$v"
__array_get A -3 v;                 check "get -3" x "$v"
v=STALE; __array_get A 3 v;         check "get out of range clears" "" "$v"
check "get out of range status"     1 "$(rc __array_get A 3)"
check "get negative out of range"   1 "$(rc __array_get A -4)"
check "get prints"                  "b c" "$(__array_get A 1)"
__array_declare A 7
check "declare again replaces"      "7|" "$(contents A)"
__array_declare A
__array_length A n;                 check "declare empty" 0 "$n"
__array_length neverdeclared n;     check "undeclared is empty" 0 "$n"

# ---- set / push / pop / shift / unshift -------------------------------------------
__array_declare S x y z
__array_set S 1 NEW;                check "set replaces" "x|NEW|z|" "$(contents S)"
__array_set S 3 end;                check "set at length appends" "x|NEW|z|end|" "$(contents S)"
__array_set S -1 LAST;              check "set negative" "x|NEW|z|LAST|" "$(contents S)"
check "set beyond the end"          1 "$(rc __array_set S 9 v)"
check "set far negative"            1 "$(rc __array_set S -9 v)"
__array_set S 0 ''
__array_get S 0 v;                  check "set empty value" "" "$v"
__array_declare P
__array_push P 1 2 3;               check "push several" "1|2|3|" "$(contents P)"
__array_push P;                     check "push nothing" "1|2|3|" "$(contents P)"
__array_pop P v;                    check "pop value" 3 "$v"
check "pop leaves the rest"         "1|2|" "$(contents P)"
check "pop prints"                  2 "$(__array_pop P)"
__array_pop P v; __array_pop P v
check "pop empty status"            1 "$(rc __array_pop P)"
v=STALE; __array_pop P v;           check "pop empty clears" "" "$v"
__array_declare Q a b c
__array_shift Q v;                  check "shift value" a "$v"
check "shift leaves the rest"       "b|c|" "$(contents Q)"
__array_unshift Q x y;              check "unshift in order" "x|y|b|c|" "$(contents Q)"
__array_unshift Q;                  check "unshift nothing" "x|y|b|c|" "$(contents Q)"
__array_declare E
check "shift empty status"          1 "$(rc __array_shift E)"
__array_unshift E only;             check "unshift onto empty" "only|" "$(contents E)"
__array_clear Q;                    check "clear" "" "$(contents Q)"
__array_push Q z;                   check "push after clear" "z|" "$(contents Q)"

# ---- join / reverse / rmdups / sort / randelement ---------------------------------
__array_declare J x y z
__array_join J , j;                 check "join" "x,y,z" "$j"
__array_join J '' j;                check "join empty separator" xyz "$j"
__array_join J ' :: ' j;            check "join long separator" "x :: y :: z" "$j"
check "join prints"                 "x-y-z" "$(__array_join J -)"
__array_declare R 1 2 3 4
__array_reverse R;                  check "reverse" "4|3|2|1|" "$(contents R)"
__array_declare R 1 2 3
__array_reverse R;                  check "reverse odd" "3|2|1|" "$(contents R)"
__array_declare D b a b c a d
__array_rmdups D;                   check "rmdups" "b|a|c|d|" "$(contents D)"
__array_declare D '' x '' y '*' '*'
__array_rmdups D;                   check "rmdups empty strings and globs" "|x|y|*|" "$(contents D)"
__array_declare T banana Apple cherry apple Banana
__array_sort T;                     check "sort" "Apple|Banana|apple|banana|cherry|" "$(contents T)"
__array_declare T 9 10 100 2
__array_sort T;                     check "sort is textual" "10|100|2|9|" "$(contents T)"
__array_declare T '' b '' a
__array_sort T;                     check "sort keeps empty strings" "||a|b|" "$(contents T)"
__array_declare T '' '' ''
__array_sort T;                     check "sort only empty strings" "|||" "$(contents T)"
__array_declare T '<x>' run -h --help 'a b'
LC_ALL=en_US.UTF-8 __array_sort T;  check "sort ignores the locale" "--help|-h|<x>|a b|run|" "$(contents T)"
__array_declare Z a b c
seen=; i=0
while [ $i -lt 200 ]; do
    __array_randelement Z v
    case $seen in *"$v"*) ;; *) seen=$seen$v ;; esac
    i=$((i + 1))
done
check "randelement reaches every element" 3 "${#seen}"
__array_declare E
check "randelement empty status"    1 "$(rc __array_randelement E)"

# ---- any text is safe in an element -----------------------------------------------
rm -f ./arr_injected_cmdsub ./arr_injected_backtick ./arr_injected_semi
__array_declare H
set -- '$HOME' '$(touch ./arr_injected_cmdsub)' '`touch ./arr_injected_backtick`' 'a b' "it's" 'say "hi"' \
       'back\slash' 'x]y' '-' '-n' '!' '<c>,0' '${PATH}' '~' '#' '*' 'a;touch ./arr_injected_semi' '(i)x'
__array_push H "$@"
__array_length H n;                 check "hostile elements: count" "$#" "$n"
i=0
for e in "$@"; do
    __array_get H "$i" got;         check "hostile element $i" "$e" "$got"
    i=$((i + 1))
done
check "no element was executed"     "" "$(ls ./arr_injected_* 2>/dev/null)"

# ---- independence, names, errors ---------------------------------------------------
__array_declare A1 one; __array_declare A1_B two
__array_push A1 more
check "array A1"                    "one|more|" "$(contents A1)"
check "array A1_B"                  "two|" "$(contents A1_B)"
check "bad array name"              2 "$(rc __array_push 'bad name' x)"
check "bad array name (digit)"      2 "$(rc __array_length 1abc)"
check "bad index"                   2 "$(rc __array_get A1 abc)"
check "empty index"                 2 "$(rc __array_get A1 '')"
check "decimal index"               2 "$(rc __array_get A1 1.5)"
check "bad outvar"                  2 "$(rc __array_get A1 0 'bad name')"
__array_undeclare A1
__array_length A1 n;                check "undeclare" 0 "$n"
check "undeclare leaves others"     "two|" "$(contents A1_B)"

# ---- a longer array ----------------------------------------------------------------
__array_declare L
i=0; while [ $i -lt 200 ]; do __array_push L "e$i"; i=$((i + 1)); done
__array_length L n;                 check "200 elements: length" 200 "$n"
__array_get L 137 v;                check "200 elements: get" e137 "$v"
__array_shift L v;                  check "200 elements: shift" e0 "$v"
__array_get L 0 v;                  check "200 elements: after shift" e1 "$v"
__array_reverse L
__array_get L 0 v;                  check "200 elements: after reverse" e199 "$v"

printf 'RESULT pass=%s fail=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
