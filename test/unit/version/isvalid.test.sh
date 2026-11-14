# import: version

test_valid() {
    for v in 5 4.3 4.3.2 1.2.3.4 0 0.0.0 v1.2.3 V2 010.02 1.0.0-rc.1 1.0.0-alpha-1 2.0+20240101 \
             v1.2.3-beta.2+exp.sha.5114f85 1.0.0--x 123456789012345678901234.1; do
        assert_ok "version.isvalid '$v'"
    done
}

test_invalid() {
    for v in '' v . 1. .1 1..2 1.x a1 1.2a '1.2 ' ' 1.2' 1.0- 1.0+ 1.0-rc..1 1.0-rc. 1.0+a+b \
             '1.0-r_c' vv1 1,2 -1 +1 1.2.3-é; do
        assert_rc 1 "version.isvalid '$v'"
    done
}

test_wrong_arguments() {
    assert_rc 2 'version.isvalid'
    assert_rc 2 'version.isvalid 1 2'
}

test_leaves_no_temporaries() {
    version.isvalid 1.2.3-rc.1+b
    version.satisfies 1.2.3 '^1.2 || 3'
    version.compare 1.0.0-rc.1 1.0.0 R
    _left=$( (set -o posix 2>/dev/null; set) | grep '^__v_' )
    assert_eq '' "$_left"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 200 'version.isvalid 1.2.3-rc.1+b5'; }
