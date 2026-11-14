# import: http.cleanup

test_removes_the_file() { : >f; HTTP_BODY=$PWD/f; http.cleanup; assert_no_file f; assert_eq "" "$HTTP_BODY"; }
test_nothing_to_remove() { HTTP_BODY=; assert_ok "http.cleanup"; }

# ---- performance ------------------------------------------------------------

test_perf() { HTTP_BODY=; assert_perf 50 500 "http.cleanup"; }
