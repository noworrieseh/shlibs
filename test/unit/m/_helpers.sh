# Shared by the lib/m tests: m_vectors runs the lines of a test/support/m vector file
# (written by test/support/m/gen_vectors.py from Python's decimal, fractions and integers).

# m_vectors FILE PREFIX OP   every line "OP A B C WANT" of FILE ('-' for no argument) is the call
# PREFIX.OP A [B [C]] OUTVAR, which must give WANT (FAIL1 / FAIL2: status 1 / 2; for isvalid the
# status itself).  Fails when FILE has no line for OP.
m_vectors() {
    local __tv_f="$TEST_ROOT/test/support/m/$1" __tv_p=$2 __tv_op=$3 __tv_n=0 op a b c want cmd x got rc
    while read -r op a b c want; do
        [ "$op" = "$__tv_op" ] || continue
        cmd="$__tv_p.$op"
        for x in "$a" "$b" "$c"; do [ "$x" = - ] || cmd="$cmd '$x'"; done
        if [ "$op" = isvalid ]; then
            eval "$cmd"; got=$?
        else
            got=; eval "$cmd got"; rc=$?
            case $rc in 1) got=FAIL1 ;; 2) got=FAIL2 ;; esac
        fi
        assert_eq "$want" "$got" "$cmd"
        __tv_n=$((__tv_n + 1))
    done < "$__tv_f"
    [ "$__tv_n" -gt 0 ] || fail "no vectors for $__tv_p.$__tv_op in $1"
}

# m_fix_wordvectors KIND OP [FASTNAME]   the fix.txt lines for OP (a wrapping or bitwise m.fix
# operation) checked another way: KIND expr evaluates m.fix.expr's expression for OP on the
# operands' words; KIND fast calls m.fix.FASTNAME on the words.  The result goes through
# m.fix.fromword before it is compared.
m_fix_wordvectors() {
    local __tw_n=0 op t a b want wa wb e r got
    while read -r op t a b want; do
        [ "$op" = "$2" ] || continue
        case $want in FAIL*) continue ;; esac
        m.fix.toword "$t" "$a" wa
        case $op in shl|shr|rotl|rotr) wb=$b ;; neg_wrap|not) wb=0 ;; *) m.fix.toword "$t" "$b" wb ;; esac
        if [ "$1" = expr ]; then
            case $op in
                neg_wrap|not) m.fix.expr "$op" "$t" wa e ;;
                shl|shr|rotl|rotr) m.fix.expr "$op" "$t" wa "$b" e ;;
                *) m.fix.expr "$op" "$t" wa wb e ;;
            esac
            r=$(( $e ))
            case $r in -9223372036854775808) r='(-9223372036854775807-1)' ;; esac
        else
            case $op in
                neg_wrap|not) eval "m.fix.$3 \"\$t\" \"\$wa\" r" ;;
                *) eval "m.fix.$3 \"\$t\" \"\$wa\" \"\$wb\" r" ;;
            esac
        fi
        m.fix.fromword "$t" "$r" got
        assert_eq "$want" "$got" "$1 $op $t $a $b"
        __tw_n=$((__tw_n + 1))
    done < "$TEST_ROOT/test/support/m/fix.txt"
    [ "$__tw_n" -gt 0 ] || fail "no vectors for $2"
}
