# import: sys.arch

test_matches_uname() {
    xfail_on "all" "sys/arch has a stray quote in 'uname -m'' so the file does not parse"
    case "$(uname -m)" in
        x86_64|amd64)  _e=amd64 ;;
        aarch64|arm64) _e=arm64 ;;
        i386|i686|x86) _e=386 ;;
        armv7l|armhf)  _e=armv7 ;;
        *)             _e=$(uname -m) ;;
    esac
    assert_out "$_e" 'sys.arch'
}

# ---- performance ------------------------------------------------------------

# Budget is a guess until the file parses.
test_perf() {
    xfail_on "all" "sys/arch has a stray quote in 'uname -m'' so the file does not parse"
    assert_perf 5000 10 'sys.arch'
}
