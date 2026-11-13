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

# ---- performance ------------------------------------------------------------

# Runs uname(1) and tr(1).
test_perf() {
    assert_perf 25000 10 'sys.os'      # runs uname: about 5 ms on macOS
}
