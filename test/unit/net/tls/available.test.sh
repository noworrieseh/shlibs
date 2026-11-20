# import: net.tls.available

# the shell TLS engine runs in bash (3.2 included) and zsh, not in sh
test_available() {
    case $TEST_SHELL in
        bash|bash3|zsh) assert_rc 0 net.tls.available ;;
        *) assert_rc 1 net.tls.available ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 20 "net.tls.available"; }
