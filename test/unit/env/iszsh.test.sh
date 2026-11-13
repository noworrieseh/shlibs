# import: env

test_iszsh() {
    case $TEST_SHELL in
        zsh) assert_ok 'env.iszsh' ;;
        *)   assert_rc 1 'env.iszsh' ;;
    esac
}
