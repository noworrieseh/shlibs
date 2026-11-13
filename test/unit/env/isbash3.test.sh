# import: env

test_isbash3() {
    case $TEST_SHELL in
        bash3) assert_ok 'env.isbash3' ;;
        *)     assert_rc 1 'env.isbash3' ;;
    esac
}
