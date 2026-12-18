# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Shared by the lib/m tests: m_vectors runs the lines of a test/support/m vector file
# (written by test/support/m/gen_vectors.py from Python's decimal, fractions and integers).

# m_vectors FILE PREFIX OP   every line "OP A B C WANT" of FILE ('-' for no argument) is the call
# PREFIX.OP A [B [C]] OUTVAR, which must give WANT (FAIL1 / FAIL2: status 1 / 2; for isvalid the
# status itself).  Fails when FILE has no line for OP.
m_vectors() {
    local __tv_f="$TEST_ROOT/test/support/m/$1" __tv_p=$2 __tv_op=$3 __tv_n=0 op a b c want cmd x got rc
    while read -r op a b c want; do
        [ "$op" = "$__tv_op" ] || continue
        # dash keeps -2^63 as a number, and ksh93 never reads a 64-bit word in arithmetic: both give it as
        # plain text; the vectors were written for the portable expression text.
        if { [ "${TEST_SHELL:-}" = dash ] || [ "${TEST_SHELL:-}" = ksh ]; } && [ "$want" = '(-9223372036854775807-1)' ]; then
            want=-9223372036854775808
        fi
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

# m_assert_minword_text WORD   the word m.fix.toword gives for -2^63 in this shell.
m_assert_minword_text() {
    case $TEST_SHELL in
        dash|ksh) assert_eq -9223372036854775808 "$1" ;;
        *) assert_eq '(-9223372036854775807-1)' "$1" ;;
    esac
}

# m_assert_minword_repr WORD EXPECTED   -2^63 is an expression in bash and zsh, a number in dash/sh.
# m_assert_minword_arith NAME   the word in NAME, read by arithmetic as a bare name, is -2^63.  Not in
# ksh93, whose arithmetic is exact only below 2^53: m.fix there never reads a 64-bit word that way.
m_assert_minword_arith() {
    [ "$TEST_SHELL" = ksh ] || assert_eq -9223372036854775807 "$(( $1 + 1 ))" "reads back as arithmetic"
}

m_assert_minword_repr() {
    case $TEST_SHELL in
        dash|ksh) assert_eq "$2" "$1" 'sh and ksh keep -2^63 as a number' ;;
        *) if [ "$2" = -9223372036854775808 ]; then
               assert_ne -9223372036854775808 "$1" '-2^63 never comes back as plain text'
           else
               assert_eq "$2" "$1"
           fi ;;
    esac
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
        if [ "$1" = expr ] && [ "${TEST_SHELL:-}" = ksh ] && { [ "$t" = i64 ] || [ "$t" = u64 ]; }; then
            # ksh93's arithmetic is exact only below 2^53: no 64-bit expression (lib/m/fix/_expr.ksh)
            e=x
            case $op in neg_wrap|not) m.fix.expr "$op" "$t" wa e ;; *) m.fix.expr "$op" "$t" wa wb e ;; esac
            assert_eq 2 $? "$1 $op $t: status 2 in ksh"; assert_empty "$e"
            __tw_n=$((__tw_n + 1))
            continue
        elif [ "$1" = expr ]; then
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
