# import: http.close

test_nothing_open() { assert_rc 0 'http.close'; assert_rc 0 'http.close'; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 200 'http.close'; }
