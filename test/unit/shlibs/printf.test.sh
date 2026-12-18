# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.printf

# p EXPECTED FORMAT [ARG...]: shlibs.printf into a variable must give EXPECTED (with status 0)
p() {
    __exp=$1
    shift
    shlibs.printf __got "$@"
    __rc=$?
    assert_eq "$__exp" "$__got" "printf $*"
    assert_eq 0 "$__rc" "status of printf $*"
}

test_plain_text_and_percent() { p 'abc' abc; p '100%' '100%%'; p '' ''; }
test_strings() {
    p 'a|b' '%s|%s' a b
    p '   ab|ab   |' '%5s|%-5s|' ab ab
    p 'ab|' '%.2s|' abcd
    p '|' '%.s|' abc
    p '    a|' '%5.1s|' abc
    p '   a|b   |' '%*s|%-*s|' 4 a -4 b
    p 'ab|' '%.*s|' 2 abcd
}
test_arguments_are_not_interpreted() { p '%d \n $x' '%s' '%d \n $x'; p '-n' '%s' -n; }
test_format_may_start_with_a_dash() { p '-x-' '-%s-' x; p '--' '--'; }
test_characters() { p 'a|' '%c|' abc; p '  a|' '%3c|' a; p 'a  |' '%-3c|' a; }
test_integers() {
    p '1|2|    3|4    |00005|+6| 7|008|     009|' '%d|%i|%5d|%-5d|%05d|%+d|% d|%.3d|%08.3d|' 1 2 3 4 5 6 7 8 9
    p '-5|-0005|+0005||1|' '%d|%05d|%+05d|%.0d|%.0d|' -5 -5 5 0 1
    p '-5 |' '%-3d|' -5
}
test_integer_arguments() {
    p '31|8|7|-16|65|66|0|' '%d|%d|%d|%d|%d|%d|%d|' 0x1f 010 +7 -0x10 "'A" '"B' "'"
    p '5|' '%d|' ' 5'
    p '0|' '%d|'
}
test_unsigned_hex_octal() {
    p '10|ff|FF|10|0xff|010|0|0|0|0XFF|' '%u|%x|%X|%o|%#x|%#o|%#X|%#x|%#o|%#X|' 10 255 255 8 255 8 0 0 0 255
    p '18446744073709551615|ffffffffffffffff|1777777777777777777777|' '%u|%x|%o|' -1 -1 -1
    p '18446744073709551606|fffffffffffffff6|' '%u|%x|' -10 -10
    p '9223372036854775809|8000000000000001|' '%u|%x|' -9223372036854775807 -9223372036854775807
    p '0000ff|  00ff|' '%06x|%6.4x|' 255 255
}
test_byte_values_are_unsigned() {
    c=$(printf '\351')
    p '233|e9|' '%d|%x|' "'$c" "'$c"
    p '255|' '%d|' "'$(printf '\377')"
}
test_escapes_in_the_format() {
    p "$(printf 'a\nb\tc\\d.')" 'a\nb\tc\\d.'
    p "$(printf '\012x')" '\012x'
    p 'A' '\101'
    p 'AB' '\x41\x42'
    p "$(printf '\004g.')" '\x4g.'
    p "$(printf '\a\b\f\r\v.')" '\a\b\f\r\v.'
    p "$(printf '\033.')" '\e.'
    p "$(printf '\377.')" '\777.'
    p 'a\qb' 'a\qb'
    p 'a\' 'a\'
}
test_b_expands_its_argument() {
    p 'aA' '%b' 'a\0101'
    p "$(printf 'x\ny.')" '%b.' 'x\ny'
    p 'x' '%b|%s' 'x\cy' z
    p 'ab' '%.2b' 'abcd'
    p '\q\' '%b' '\q\'
}
test_the_format_is_reused_for_extra_arguments() {
    p 'a,b,c,' '%s,' a b c
    p 'ab,c,' '%s%s,' a b c
    p 'x' 'x' a b
    p '|0|' '%s|%d|'
}
test_floats() { p '1.500000|2.35|1.000000e+03|0.5|' '%f|%.2f|%e|%g|' 1.5 2.345 1000 0.5; }
test_newlines_are_kept() { shlibs.printf v 'a\n\n'; assert_eq "a

" "$v"; }
test_prints_without_a_newline_when_outvar_is_empty() { run "shlibs.printf '' 'x=%d|' 1"; assert_eq 'x=1|' "$OUT"; }
test_the_callers_locale_is_restored() {
    LC_ALL=en_US.UTF-8
    shlibs.printf v '%d' "'A"
    assert_eq en_US.UTF-8 "$LC_ALL"
    unset LC_ALL
    shlibs.printf v '%s' x
    assert_eq unset "${LC_ALL-unset}"
}
test_bytes_not_characters() {
    LC_ALL=en_US.UTF-8
    shlibs.printf v '%.1s|%c|%d' 'é' 'é' "'é"
    unset LC_ALL
    assert_eq "$(printf '\303|\303|195')" "$v"
}
test_invalid_numbers_are_status_1() {
    assert_rc 1 "shlibs.printf v '%d' 1a"
    assert_rc 1 "shlibs.printf v '%d' 08"
}
test_invalid_conversion_is_status_1() { assert_rc 1 "shlibs.printf v '%y'"; assert_rc 1 "shlibs.printf v 'a%'"; }
test_usage_errors() {
    assert_rc 2 "shlibs.printf v"
    assert_rc 2 "shlibs.printf 'bad name' x"
    assert_rc 2 "shlibs.printf"
}
test_outvar_may_be_any_name() { shlibs.printf __shlibs_pf_out '%s' ok; assert_eq ok "$__shlibs_pf_out"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=2500 ;;   # the shell-code formatter: about 440 us for three conversions
        *) _budget=250 ;;     # printf -v: about 30 us
    esac
    assert_perf "$_budget" 500 "shlibs.printf v '%s=%05d|%x' key 42 255"
}
