# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.order
# import: ext.tool.openssl.avail
# import: ext.tool.gnutls.avail

test_a_valid_order_is_returned() {
    ext.order 'gnutls openssl' 'openssl gnutls' v
    assert_eq 0 "$?"
    assert_eq 'gnutls openssl' "$v"
}

test_empty_and_bad_names_are_refused() {
    v=stale
    assert_rc 2 "ext.order '' 'openssl gnutls' v"
    assert_empty "$v" "OUTVAR cleared"
    assert_rc 2 "ext.order 'openssl bad' 'openssl gnutls' v"
    assert_rc 2 "ext.order 'openssl  gnutls' 'openssl gnutls' v"
    assert_rc 2 "ext.order ' openssl' 'openssl gnutls' v"
    assert_rc 2 "ext.order 'openssl x' 'openssl gnutls' v"
}

test_a_repeated_tool_is_refused() {
    assert_rc 2 "ext.order 'openssl openssl' 'openssl gnutls' v"
}

test_a_setting_only_order_checks_providers() {
    ext.order 'gnutls openssl' v
    assert_eq 0 "$?"
    assert_eq 'gnutls openssl' "$v"
}

test_a_setting_only_order_refuses_unknown_or_unsafe_names() {
    v=stale
    assert_rc 2 "ext.order 'openssl bogus' v"
    assert_empty "$v"
    assert_rc 2 "ext.order 'openssl;touch' v"
    assert_rc 2 "ext.order 'openssl gnutls' 1bad"
}

test_a_bad_outvar_is_refused() {
    assert_rc 2 "ext.order 'openssl gnutls' 'openssl gnutls' 1bad"
}

test_perf() {
    assert_perf 250 1000 "ext.order 'openssl gnutls' 'openssl gnutls' v"
}
