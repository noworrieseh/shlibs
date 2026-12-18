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

test_valid_values() {
    : > in.txt
    parse -m 2.5 -t ext -b 'a=1' -o out.txt -i in.txt -d x -d @in.txt -X GET -v in.txt
    for k in --max-time --tls --cookie --output --input --data --request --verbose '<file>'; do
        docopt.validation.check S A "$k" msg; assert_eq 0 $? "$k: $msg"
    done
}
test_a_value_that_does_not_match_is_1() {
    parse -m abc
    docopt.validation.check S A --max-time msg; assert_eq 1 $?
    assert_eq 'expected a non-negative number: abc' "$msg"
    parse -m -1
    docopt.validation.check S A --max-time msg; assert_eq 1 $? 'negative'
    parse -t gnutls
    docopt.validation.check S A --tls msg; assert_eq 1 $?; assert_eq 'expected one of shell, ext: gnutls' "$msg"
    parse -X ''
    docopt.validation.check S A --request msg; assert_eq 1 $?; assert_eq 'blank argument where content is expected' "$msg"
}
test_alternatives_and_the_last_ones_reason() {
    parse -b 'session=1'
    docopt.validation.check S A --cookie; assert_eq 0 $? 'a cookie string'
    parse -b /no/such/jar
    docopt.validation.check S A --cookie; assert_eq 0 $? 'a file that need not exist'
    parse -b ''
    docopt.validation.check S A --cookie msg; assert_eq 1 $?; assert_eq 'not a valid pathname: ' "$msg" 'the last format says why'
}
test_file_formats_fail_with_3() {
    mkdir d
    parse -i /no/such/file
    docopt.validation.check S A --input msg; assert_eq 3 $?; assert_eq 'cannot open /no/such/file: no such file' "$msg"
    parse -i d
    docopt.validation.check S A --input msg; assert_eq 3 $?; assert_eq 'd is a directory' "$msg"
    parse -o /no/such/dir/out
    docopt.validation.check S A --output msg; assert_eq 3 $?; assert_eq 'cannot write /no/such/dir/out: no such directory /no/such/dir' "$msg"
    parse -o d
    docopt.validation.check S A --output msg; assert_eq 3 $? 'a directory'
    parse -o - -i -
    docopt.validation.check S A --output; assert_eq 0 $? 'stdout'
    docopt.validation.check S A --input; assert_eq 0 $? 'stdin'
}
test_outfile_creates_nothing() {
    parse -o new.txt
    docopt.validation.check S A --output; assert_eq 0 $?
    [ ! -e new.txt ] || fail 'new.txt was created'
}
test_every_element_of_a_list() {
    : > ok.txt
    parse -d a -d @ok.txt -d @missing.txt
    docopt.validation.check S A --data msg; assert_eq 3 $?; assert_eq 'cannot read missing.txt' "$msg"
    parse ok.txt nothere.txt
    docopt.validation.check S A '<file>' msg; assert_eq 3 $? 'the second argument'
}
test_not_given_and_unregistered_are_not_checked() {
    parse
    for k in --max-time --input '<file>' --data; do
        docopt.validation.check S A "$k"; assert_eq 0 $? "$k not given"
    done
    parse -v
    docopt.validation.check S A --verbose; assert_eq 0 $? 'a flag with no format'
}
test_regex() {
    data.map.global R
    docopt.validation.add R --request 'regex:[A-Z]+'
    parse -X POST; docopt.validation.check R A --request; assert_eq 0 $?
    parse -X 'POST x'; docopt.validation.check R A --request; assert_eq 1 $? 'anchored at both ends'
}
test_wrong_arguments() {
    parse
    run "docopt.validation.check S A"; assert_eq 2 "$RC"
    run "docopt.validation.check NOTAMAP A --tls"; assert_eq 2 "$RC"
    run "docopt.validation.check S A --tls 'bad name'"; assert_eq 2 "$RC"
}
test_perf() {
    parse -m 2.5
    case $TEST_SHELL in bash3|dash) _budget=1000 ;; *) _budget=500 ;; esac
    assert_perf "$_budget" 300 'docopt.validation.check S A --max-time'
}
