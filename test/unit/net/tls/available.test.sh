# import: net.tls.available

# the shell TLS engine runs in bash (3.2 included), zsh and sh (with nc, ncat or socat)
test_available() { assert_rc 0 net.tls.available; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 20 "net.tls.available"; }
