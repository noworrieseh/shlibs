# import: env

test_isbash() {
    case $TEST_SHELL in
        bash|bash3) assert_ok 'env.isbash' ;;
        *)          assert_rc 1 'env.isbash' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.isbash'
}
