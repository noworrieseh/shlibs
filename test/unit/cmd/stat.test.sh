# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.stat
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

# cmd.stat is this system's stat
test_same_as_stat() {
    case $(uname) in
        Darwin|*BSD) for f in '%z' '%Lp %Sp' '%HT %N' '%u:%g %l'; do same_out "stat -f '$f' nl.txt empty.txt" "cmd.stat -f '$f' nl.txt empty.txt"; done ;;
        *)           for f in '%s' '%a %A' '%F %n' '%u:%g %h'; do same_out "stat -c '$f' nl.txt empty.txt" "cmd.stat -c '$f' nl.txt empty.txt"; done ;;
    esac
}

test_var() {
    case $(uname) in
        Darwin|*BSD) cmd.stat --var v -f %z nl.txt ;;
        *)           cmd.stat --var v -c %s nl.txt ;;
    esac
    assert_eq "$(printf '66\nX')" "${v}X"
}

test_missing_file_fails() {
    assert_rc 1 'cmd.stat nosuch.txt 2>/dev/null'
}

# ---- performance ------------------------------------------------------------

# runs stat(1)
test_perf() {
    case $(uname) in Darwin|*BSD) _f=-f ;; *) _f=-c ;; esac
    assert_perf 25000 20 "cmd.stat --var v $_f %z nl.txt"
}
