# import: sys.os

test_matches_uname() {
    case "$(uname -s)" in
        Darwin) _e=macos ;;
        Linux)  _e=linux ;;
        *BSD)   _e=bsd ;;
        *)      _e=unknown ;;
    esac
    assert_out "$_e" 'sys.os'
}
