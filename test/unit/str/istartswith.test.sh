# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.istartswith
# import: str.iendswith

test_prefixes() {
    assert_ok "str.istartswith hello HE"
    assert_ok "str.istartswith hello he"
    assert_fails "str.istartswith hello lo"
    assert_ok "str.istartswith abc abc"
    assert_ok "str.istartswith abc ''"
    assert_ok "str.istartswith '' ''"
    assert_fails "str.istartswith ab abc"
}
test_suffixes() {
    assert_ok "str.iendswith hello LO"
    assert_ok "str.iendswith hello lo"
    assert_fails "str.iendswith hello he"
    assert_ok "str.iendswith abc abc"
    assert_ok "str.iendswith abc ''"
    assert_ok "str.iendswith '' ''"
    assert_fails "str.iendswith ab abc"
}
test_literal_not_a_glob() {
    assert_fails "str.istartswith abc '?c'"
    assert_ok "str.istartswith '*x' '*'"
    assert_ok "str.iendswith 'x*' '*'"
    assert_fails "str.istartswith abc '[a]'"
}
test_wrong_number_of_arguments() {
    assert_rc 2 "str.istartswith a"
    assert_rc 2 "str.istartswith a b c"
    assert_rc 2 "str.iendswith a"
    assert_rc 2 "str.iendswith a b c"
}

test_utf8_prefix() {
    LC_ALL=en_US.UTF-8
    str.istartswith 'Éa' 'é'; a=$?; str.istartswith 'éa' 'ÉA'; b=$?; str.istartswith 'é' 'éé'; c=$?
    unset LC_ALL
    assert_eq "0 0 1" "$a $b $c"
}

test_utf8_suffix() {
    LC_ALL=en_US.UTF-8
    str.iendswith 'aÉ' 'é'; a=$?; str.iendswith 'xÉü' 'éÜ'; b=$?; str.iendswith 'é' 'éé'; c=$?
    unset LC_ALL
    assert_eq "0 0 1" "$a $b $c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'str.istartswith hello HE'
    assert_perf 2500 200 'str.iendswith hello LO'
}
