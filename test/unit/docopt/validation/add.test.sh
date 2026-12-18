# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: docopt.validation
# import: data.map

test_formats_are_stored_in_the_callers_map() {
    data.map.global S
    docopt.validation.add S --max-time unumber; assert_eq 0 $?
    data.map.get S --max-time v; assert_eq unumber "$v"
    docopt.validation.add S --cookie 'glob:*=*' file
    data.map.get S --cookie v; assert_eq "glob:*=*
file" "$v" 'alternatives, one per line'
    docopt.validation.add S --cookie str
    data.map.get S --cookie v; assert_eq str "$v" 'adding again replaces'
}
test_every_kind_of_format_is_known() {
    data.map.global S
    for f in str file infile outfile 'enum:a|b' 'glob:*.txt' 'regex:[0-9]+' fn:my_check integer uinteger number unumber port bool url path; do
        run "docopt.validation.add S k '$f'"; assert_eq 0 "$RC" "$f"
    done
}
test_unknown_formats_are_refused() {
    data.map.global S
    for f in nosuchvalidator 'Bad' enum: glob: regex: fn: 'fn:1x' 'fn:a b' ''; do
        run "docopt.validation.add S k '$f'"; assert_eq 2 "$RC" "[$f]"
    done
    run "docopt.validation.add S k 'glob:a
b'"; assert_eq 2 "$RC" 'a newline'
}
test_wrong_arguments() {
    data.map.global S
    run "docopt.validation.add S k"; assert_eq 2 "$RC" 'no format'
    run "docopt.validation.add S '' str"; assert_eq 2 "$RC" 'empty key'
    run "docopt.validation.add NOTAMAP k str"; assert_eq 2 "$RC" 'not a map'
}
test_perf() {
    data.map.global S
    case $TEST_SHELL in bash3|dash) _budget=400 ;; *) _budget=200 ;; esac
    assert_perf "$_budget" 300 'docopt.validation.add S --max-time unumber'
}
