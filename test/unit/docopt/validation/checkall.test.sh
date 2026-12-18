# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: docopt.validation
# import: data.map
# import: shell.retvar

DOC='Usage: prog [options] [-d DATA]... [<file>...]

Options:
  -m, --max-time SECS   time limit
  -t, --tls ENGINE      engine
  -b, --cookie DATA     cookies
  -o, --output FILE     output
  -i, --input FILE      input
  -d, --data DATA       data
  -X, --request M       method
  -v, --verbose         more'

setup() {
    data.map.global S
    docopt.validation.add S --max-time unumber
    docopt.validation.add S --tls 'enum:shell|ext'
    docopt.validation.add S --cookie 'glob:*=*' file
    docopt.validation.add S --output outfile
    docopt.validation.add S --input infile
    docopt.validation.add S --data fn:check_data
    docopt.validation.add S --request str
    docopt.validation.add S '<file>' infile
}
# a custom format: @FILE must be readable, anything else is fine
check_data() {
    case $1 in
        @*) [ -r "${1#@}" ] && return 0; shell.retvar "$2" "cannot read ${1#@}"; return 3 ;;
    esac
    return 0
}
parse() { docopt.parse --var A "$DOC" "$@"; }

test_all_valid() {
    : > in.txt
    parse -m 2.5 -t ext -b 'a=1' -o out.txt -i in.txt -d x -d @in.txt -X GET -v in.txt
    docopt.validation.checkall S A k msg
    assert_eq 0 $? "$k: $msg"
}
test_first_failure_is_reported() {
    parse -m abc -t gnutls
    docopt.validation.checkall S A k msg
    assert_eq 1 $?
    assert_eq '--max-time' "$k"
    assert_eq 'expected a non-negative number: abc' "$msg"
}
test_file_error_status_3() {
    parse -i /no/such/file
    docopt.validation.checkall S A k msg
    assert_eq 3 $?
    assert_eq '--input' "$k"
    assert_eq 'cannot open /no/such/file: no such file' "$msg"
}
test_list_checks_every_element() {
    : > ok.txt
    parse -d a -d @ok.txt -d @missing.txt
    docopt.validation.checkall S A k msg
    assert_eq 3 $?
    assert_eq '--data' "$k"
    assert_eq 'cannot read missing.txt' "$msg"
}
test_not_given_and_unregistered_are_not_checked() {
    parse -v
    docopt.validation.checkall S A k msg
    assert_eq 0 $? "$k: $msg"
}
test_wrong_arguments() {
    parse
    run "docopt.validation.checkall S A"; assert_eq 2 "$RC"
    run "docopt.validation.checkall NOTAMAP A k"; assert_eq 2 "$RC"
    run "docopt.validation.checkall S A 'bad name'"; assert_eq 2 "$RC"
}
test_perf() {
    parse -m 2.5
    # checks every key in ARGS_NAMES (flags/counts/lists too), so much more than one check
    case $TEST_SHELL in
        bash3) _budget=25000 ;;
        dash) _budget=10000 ;;
        zsh) _budget=7500 ;;
        *) _budget=10000 ;;
    esac
    assert_perf "$_budget" 100 'docopt.validation.checkall S A k msg'
}
