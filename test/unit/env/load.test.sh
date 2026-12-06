# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.load

envfile() { printf '%s\n' "$@" > .env; }

test_forms() {
    envfile '# comment' '' 'A=plain' 'B = x' 'export C=exp' "D='single \$x \"q\"'" 'E="dq \"x\" \\ \$y\ttab"' \
        'F=  spaced value   # comment' 'G=hash#inside' 'H=' "I=''" '  J=indented'
    sed -i.bak '/^B = x$/d' .env
    unset A C D E F G H I J
    env.load .env
    assert_eq 0 $?
    assert_eq plain "$A" A
    assert_eq exp "$C" C
    assert_eq 'single $x "q"' "$D" D
    assert_eq "$(printf 'dq "x" \\ $y\ttab')" "$E" E
    assert_eq 'spaced value' "$F" F
    assert_eq 'hash#inside' "$G" G
    assert_eq '' "$H" H
    assert_eq '' "$I" I
    assert_eq indented "$J" J
}

test_exported_unless_n() {
    envfile 'LX=1'
    unset LX
    env.load .env
    assert_eq 1 "$(sh -c 'printf %s "$LX"')"
    envfile 'LN=1'
    unset LN
    env.load -n .env
    assert_eq '' "$(sh -c 'printf %s "${LN-}"')"
    assert_eq 1 "$LN"
}

test_existing_kept_unless_o() {
    envfile 'K=new'
    K=old
    env.load .env; assert_eq old "$K"
    env.load -o .env; assert_eq new "$K"
}

test_nothing_is_run() {
    envfile 'A=$(touch pwned)' 'B=`touch pwned2`' 'C="$(touch pwned3)"'
    env.load -o .env
    assert_fails "[ -e pwned ] || [ -e pwned2 ] || [ -e pwned3 ]"
    assert_eq '$(touch pwned)' "$A"
}

test_bad_line_changes_nothing() {
    envfile 'OK1=1' 'not a pair' 'OK2=2'
    unset OK1 OK2
    run "env.load .env"
    assert_eq 1 "$RC"
    assert_contains "$ERR" ".env:2:"
    env.load .env 2>/dev/null
    assert_eq unset "${OK1-unset}"
}

test_bad_lines() {
    for l in "1X=1" "UID=0" "A='open" 'A="open' "A='x' trailing" 'A=" \' ; do
        envfile "$l"
        assert_rc 1 "env.load .env 2>/dev/null"
    done
}

test_crlf_file() {
    printf 'W=win\r\nV="q"\r\n' > .env
    unset W V
    env.load .env
    assert_eq win "$W"
    assert_eq q "$V"
}

test_usage() {
    assert_rc 1 "env.load nosuch"
    assert_rc 2 "env.load"
    assert_rc 2 "env.load -x .env"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    envfile 'A=1' 'B="two words"' "C='three'" '# c' 'export D=4'
    assert_perf 2500 100 'env.load -o .env'
}
