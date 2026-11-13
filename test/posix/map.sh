# Tests the POSIX sh emulation of lib/map (lib/map/sh, clear.sh, undeclare.sh).
# Plain POSIX sh only, so any POSIX shell can run it:   <shell> test/posix/map.sh
# Run from the repository root.  shlibs itself does not load in dash or ksh yet, so this
# sources the backend files directly.

ROOT=${MAP_TEST_ROOT:-.}
for f in common get set has delete keys values declare clear undeclare; do
    . "$ROOT/lib/map/$f"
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

# ---- basics -------------------------------------------------------------------------
__map_declare T
__map_set T color blue
__map_get T color v;           check "get"                    blue "$v"
__map_set T color red
__map_get T color v;           check "overwrite"              red "$v"
__map_get T missing v;         check "missing key is empty"   "" "$v"
v=STALE; __map_get T missing v; check "missing clears outvar" "" "$v"
__map_set T empty ""
__map_get T empty v;           check "empty value"            "" "$v"
check "has existing"                 0 "$(rc __map_has T color)"
check "has empty value"              0 "$(rc __map_has T empty)"
check "has missing"                  1 "$(rc __map_has T nosuch)"
check "has empty key"                1 "$(rc __map_has T '')"
__map_set T empty ""
__map_keys T k
n=0; for x in $k; do n=$((n + 1)); done
check "empty value set twice keeps one key (2 keys total)" 2 "$n"

# printing forms
check "get prints"   "red"  "$(__map_get T color)"
check "keys prints"  "color
empty" "$(__map_keys T)"

# ---- delete / values / clear -------------------------------------------------------
__map_set T a 1; __map_set T b 2; __map_set T c 3
__map_delete T b
check "delete removes"         1 "$(rc __map_has T b)"
check "delete keeps others"    0 "$(rc __map_has T c)"
__map_get T c v;           check "other value intact" 3 "$v"
__map_delete T nosuch;     check "delete missing is harmless" 0 "$?"
__map_set T b 9
__map_get T b v;           check "set after delete" 9 "$v"
__map_values T vals
check "values" "red

1
3
9" "$vals"
__map_clear T
__map_keys T k;            check "clear empties" "" "$k"
__map_set T x 1
__map_get T x v;           check "set after clear" 1 "$v"

# ---- any key is safe ---------------------------------------------------------------
rm -f ./sh_injected_cmdsub ./sh_injected_backtick ./sh_injected_semi
__map_declare H
set -- '$HOME' '$(touch ./sh_injected_cmdsub)' '`touch ./sh_injected_backtick`' 'a b' "it's" 'say "hi"' \
       'back\slash' 'x]y' 'x[y' '-' '--' '-n' '!' '<c>,0' '${PATH}' '~' '#' '*' '@' 'a;touch ./sh_injected_semi' '(i)x'
for k in "$@"; do
    __map_set H "$k" "v:$k"
    __map_get H "$k" got;  check "get [$k]" "v:$k" "$got"
    check "has [$k]" 0 "$(rc __map_has H "$k")"
done
for k in "$@"; do
    __map_delete H "$k"
    check "delete [$k]" 1 "$(rc __map_has H "$k")"
done
check "no key was executed" "" "$(ls ./sh_injected_* 2>/dev/null)"

# ---- arrays are independent ------------------------------------------------------
__map_declare A; __map_declare A_B
__map_set A B_x one; __map_set A_B x two
__map_get A B_x v;   check "array A"   one "$v"
__map_get A_B x v;   check "array A_B" two "$v"

# ---- output variables, names -------------------------------------------------------
check "bad array name"   2 "$(rc __map_set 'bad name' k v)"
check "bad array name 2" 2 "$(rc __map_get 1abc k)"
check "bad outvar"       2 "$(rc __map_get T x 'bad name')"
check "bad outvar keys"  2 "$(rc __map_keys T 'bad name')"

# ---- instance aliases (aliases only expand in code parsed after they exist) --------
__map_declare I
eval 'I.set color green'
eval 'I.get color v';             check "alias get" green "$v"
eval 'I.has color';               check "alias has" 0 "$?"
eval 'I.delete color'
eval 'I.has color';               check "alias delete" 1 "$?"
eval 'I.undeclare'
eval 'I.get color v' 2>/dev/null; check "alias gone after undeclare (status)" "1" "$([ $? -ne 0 ] && echo 1 || echo 0)"
eval "[ -z \"\${I__tab-}\" ]";    check "variables gone after undeclare" 0 "$?"

# ---- a longer array ----------------------------------------------------------------
__map_declare L
i=0; while [ $i -lt 100 ]; do __map_set L "key$i" "val$i"; i=$((i + 1)); done
__map_get L key57 v;         check "100 keys: get"    val57 "$v"
__map_delete L key57
check "100 keys: delete" 1 "$(rc __map_has L key57)"
__map_keys L k
n=0; for x in $k; do n=$((n + 1)); done
check "100 keys: count" 99 "$n"

printf 'RESULT pass=%s fail=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
