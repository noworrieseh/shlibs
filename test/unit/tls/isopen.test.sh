# import: tls.isopen

test_nothing_open() { assert_fails 'tls.isopen'; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'tls.isopen'; }
