# import: net.http.close

test_nothing_open() { assert_rc 0 'net.http.close'; assert_rc 0 'net.http.close'; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 200 'net.http.close'; }