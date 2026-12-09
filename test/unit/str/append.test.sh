# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.append

test_appends() {
    v=abc; str.append v def; assert_eq 0 "$?"; assert_eq abcdef "$v"
    str.append v 1; str.append v 2; assert_eq abcdef12 "$v" "repeated calls build up the value"
}
test_nothing_is_printed() { assert_out "" "v=a; str.append v b"; }
test_unset_variable_counts_as_empty() { unset v; str.append v x; assert_eq 0 "$?"; assert_eq x "$v"; }
test_empty_variable() { v=; str.append v x; assert_eq x "$v"; }
test_empty_string_changes_nothing() { v=abc; str.append v ''; assert_eq 0 "$?"; assert_eq abc "$v"; v=; str.append v ''; assert_eq "" "$v"; }

# STRING is data, never evaluated, split or matched
test_string_is_literal() {
    v=; str.append v '$HOME `date` $(date) \n \\ & %s'; assert_eq '$HOME `date` $(date) \n \\ & %s' "$v"
    v=a; str.append v "it's \"quoted\""; assert_eq "ait's \"quoted\"" "$v"
    v=a; str.append v '*'; assert_eq 'a*' "$v" "no globbing"
    v=a; str.append v '  b   c  '; assert_eq 'a  b   c  ' "$v" "no word splitting"
    v=a; str.append v '-n'; assert_eq 'a-n' "$v" "a leading dash is not an option"
    v=a; str.append v '${v}'; assert_eq 'a${v}' "$v" "no expansion of STRING"
}
test_the_current_value_is_literal_too() {
    v='$HOME *'; str.append v ' x'; assert_eq '$HOME * x' "$v"
}
test_newlines() {
    v="a
"; str.append v "b
"; assert_eq "a
b
" "$v" "trailing newlines are kept"
}
test_utf8() { v=é; str.append v '日本'; str.append v '€'; assert_eq 'é日本€' "$v"; }
test_builds_a_long_value() {
    v=; _i=0
    while [ "$_i" -lt 3000 ]; do str.append v 0123456789; _i=$((_i + 1)); done
    assert_eq 30000 "${#v}"
    case $v in 0123456789012345678901234567890123456789*9) ;; *) fail "wrong start or end" ;; esac
}

# no locals of its own: any variable name works, including the reserved __str_* ones
test_any_variable_name_works() {
    for _n in s v out pre rest n IFS_ __str_append __str_replace_s __srp_out; do
        eval "$_n=a"; str.append "$_n" b
        eval "_v=\$$_n"; assert_eq ab "$_v" "$_n"
    done
}
test_appends_to_a_local_of_the_caller() {
    _f() { local lv=x; str.append lv y; assert_eq xy "$lv"; }
    _f
}

test_bad_arguments() {
    assert_rc 2 'str.append'
    assert_rc 2 'str.append v'
    assert_rc 2 'str.append v a b'
}
test_bad_variable_name() {
    assert_rc 2 'str.append 1bad x'
    assert_rc 2 "str.append 'bad name' x"
    assert_rc 2 "str.append '' x"
    assert_rc 2 'str.append a-b x'
}
test_name_is_never_evaluated() {
    _sentinel=/tmp/shlibs-str-append-$$
    rm -f "$_sentinel"
    str.append "v;touch $_sentinel" x; assert_eq 2 "$?"
    str.append "\$(touch $_sentinel)" x; assert_eq 2 "$?"
    assert_no_file "$_sentinel"
    rm -f "$_sentinel"
}
test_variable_is_unchanged_on_error() { v=abc; str.append v a b; assert_eq abc "$v"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 "v=abc; str.append v def"
}
