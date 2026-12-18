# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map
# import: data.array

. "$TEST_ROOT/test/unit/docopt/_usage.sh"

USAGE='Usage:
  prog [-v...] [-k] [-H HEADER]... [--name=NAME] [--agent=AGENT] [--tls=TLS] [<url>...]

Options:
  -v              Verbose (a count)
  -k              A flag
  -H HEADER       A header (repeatable)
  --name=NAME     A name
  --agent=AGENT   The agent [default: prog/1]
  --tls=TLS       The engine
'

parse() { docopt.parse --var A "$USAGE" "$@"; }

# walk: the loop of the docs, one "KEY TYPE|ELEMENT|..." record per key in WALK, each ending in ;
walk() {
    WALK=
    data.array.local got
    docopt.iter --var A it || return
    while docopt.next it k t got; do
        data.array.length got n
        s= i=0
        while [ "$i" -lt "$n" ]; do data.array.get got "$i" v; s="$s|$v"; i=$((i + 1)); done
        WALK="$WALK$k $t$s;"
    done
}

test_every_type() {
    parse -v -v -k -H a -H 'b c' --name x u1 u2
    walk
    assert_eq '-v int|2;-k bool;-H list|a|b c;--name str|x;--agent str|prog/1;<url> list|u1|u2;' "$WALK"
}

test_unset_keys_are_skipped() {
    parse -k
    walk
    assert_eq '-k bool;--agent str|prog/1;' "$WALK"
}

test_only_defaults() {
    parse
    walk
    assert_eq '--agent str|prog/1;' "$WALK"
}

test_empty_string_is_set() {
    parse --name '' --agent ''
    walk
    assert_eq '--name str|;--agent str|;' "$WALK"
}

test_a_count_of_one() {
    parse -v
    walk
    assert_eq '-v int|1;--agent str|prog/1;' "$WALK"
}

test_values_intact() {
    nl='
'
    parse -H "a${nl}b" -H '*' -H ' x  y ' --name '$(echo no)'
    data.array.local got
    docopt.iter --var A it
    while docopt.next it k t got; do
        case $k in
            -H)
                data.array.length got n; assert_eq 3 "$n"
                data.array.get got 0 v; assert_eq "a${nl}b" "$v"
                data.array.get got 1 v; assert_eq '*' "$v"
                data.array.get got 2 v; assert_eq ' x  y ' "$v" ;;
            --name)
                data.array.get got 0 v; assert_eq '$(echo no)' "$v" ;;
        esac
    done
}

test_array_is_replaced_for_each_key() {
    parse -k -H a -H b
    data.array.local got
    docopt.iter --var A it
    docopt.next it k t got; assert_eq -k "$k"
    data.array.length got n; assert_eq 0 "$n"
    docopt.next it k t got; assert_eq -H "$k"
    data.array.length got n; assert_eq 2 "$n"
    docopt.next it k t got; assert_eq --agent "$k"
    data.array.length got n; assert_eq 1 "$n"
}

test_status_1_at_the_end() {
    parse
    data.array.local got
    docopt.iter --var A it
    docopt.next it k t got; assert_eq 0 "$?"
    k=keep
    docopt.next it k t got; assert_eq 1 "$?"
    assert_eq keep "$k"
    # the cursor is gone
    docopt.next it k t got; assert_eq 2 "$?"
}

test_break_and_iterfree() {
    parse -k -H a
    data.array.local got
    docopt.iter --var A it
    while docopt.next it k t got; do break; done
    assert_eq -k "$k"
    data.array.iterfree it
    docopt.next it k t got; assert_eq 2 "$?"
}

test_default_docopt_var() {
    docopt.parse "$USAGE" -H one
    data.array.local got
    docopt.iter it
    docopt.next it k t got; assert_eq -H "$k"
    assert_eq list "$t"
    data.array.get got 0 v; assert_eq one "$v"
}

test_sees_the_latest_parse() {
    parse -k
    walk; assert_eq '-k bool;--agent str|prog/1;' "$WALK"
    parse --name y
    walk; assert_eq '--name str|y;--agent str|prog/1;' "$WALK"
}

test_wrong_arguments() {
    parse -k
    data.array.local got
    docopt.iter --var A it
    run "docopt.next it k t"; assert_eq 2 "$RC"
    run "docopt.next it k t got extra"; assert_eq 2 "$RC"
    run "docopt.next it 'bad name' t got"; assert_eq 2 "$RC"
    run "docopt.next it it t got"; assert_eq 2 "$RC"
    run "docopt.next it k t it"; assert_eq 2 "$RC"
    run "docopt.next it k t notanarray"; assert_eq 2 "$RC"
    run "docopt.next nocursor k t got"; assert_eq 2 "$RC"
    # nothing was consumed by the refused calls
    docopt.next it k t got; assert_eq 0 "$?"
    assert_eq -k "$k"
}

test_not_a_docopt_cursor() {
    data.array.local names got
    data.array.fill names a b
    data.array.iter names it
    run "docopt.next it k t got"; assert_eq 2 "$RC"
}

test_perf() {
    parse -v -v -k -H a -H 'b c' --name x u1 u2
    data.array.local got
    case $TEST_SHELL in bash3|dash) _budget=12000 ;; *) _budget=6000 ;; esac
    assert_perf "$_budget" 100 'docopt.iter --var A it; while docopt.next it k t got; do :; done'
}
