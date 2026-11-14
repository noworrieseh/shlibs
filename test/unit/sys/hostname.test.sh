# import: sys.hostname

test_hostname() {
    sys.hostname h
    assert_eq 0 $?
    assert_eq "$(uname -n)" "$h"
}

test_bad_outvar() {
    assert_rc 2 "sys.hostname 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _b=250
    assert_perf "$_b" 200 'sys.hostname h'
}
