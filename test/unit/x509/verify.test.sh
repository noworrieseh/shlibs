# import: x509.verify
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { have_openssl && make_certs; }

test_other_shells_report_status_2() { pure_bash && return 0; assert_rc 2 "x509.verify localhost ca.pem leaf.pem 2>/dev/null"; }
test_valid_chain() {
    only_bash || return 0
    have_openssl || { skip_on bash "openssl is needed to make test certificates" && return 0; }
    x509.verify localhost ca.pem leaf.pem; assert_eq 0 $? "$X509_ERROR"
}
test_wrong_host() {
    only_bash || return 0
    have_openssl || return 0
    x509.verify example.com ca.pem leaf.pem; assert_eq 1 $?
    assert_eq 'certificate hostname does not match' "$X509_ERROR"
}
test_untrusted_ca() {
    only_bash || return 0
    have_openssl || return 0
    x509.verify localhost other.pem leaf.pem; assert_eq 1 $?
    assert_nonempty "$X509_ERROR"
}
test_missing_file() { only_bash || return 0; x509.verify localhost ca.pem nope.pem; assert_eq 1 $?; assert_eq 'cannot read nope.pem' "$X509_ERROR"; }
test_bad_arguments() { only_bash || return 0; assert_rc 2 "x509.verify localhost ca.pem"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    only_bash || return 0
    have_openssl || return 0
    assert_perf 45000000 1 "x509.verify localhost ca.pem leaf.pem"   # one P-256 signature: about 11 s
}
