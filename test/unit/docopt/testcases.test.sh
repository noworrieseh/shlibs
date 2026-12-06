# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.array
#
# docopt-ng's language-agnostic test suite (tests/testcases.docopt from
# github.com/jazzband/docopt-ng, the maintained Python docopt): every case must give what
# docopt-ng gives, values and types.  _testcases.sh is generated from it by gen_testcases.py; regenerate it
# when the suite changes.
#
# _extracases.sh, generated the same way from extracases.docopt, adds what that suite does not
# cover (numbers in ARGV, descriptions anywhere, help-text errors, prefixes, duplicate
# descriptions); its expected results were produced by docopt-ng too.
. "$TEST_ROOT/test/unit/docopt/_testcases.sh"
. "$TEST_ROOT/test/unit/docopt/_extracases.sh"

# tc N EXPECTED DOC ARG...: one case; failures are collected in TC_FAILS
tc() {
    data.array.isarray _tc_lines || data.array.global _tc_lines
    _tc_n=$1 _tc_exp=$2 _tc_doc=$3
    shift 3
    DOCOPT_NO_HELP=1 docopt.parse "$_tc_doc" "$@" 2>/dev/null
    _tc_rc=$?
    if [ "$_tc_exp" = user-error ]; then
        [ "$_tc_rc" != 0 ] || TC_FAILS="$TC_FAILS $_tc_n"
        return 0
    fi
    [ "$_tc_rc" = 0 ] || { TC_FAILS="$TC_FAILS $_tc_n"; return 0; }
    data.array.clear _tc_lines
    data.array.length DOCOPT_NAMES _tc_nn
    _tc_i=0
    while [ "$_tc_i" -lt "$_tc_nn" ]; do
        data.array.get DOCOPT_NAMES "$_tc_i" _tc_k
        data.map.get DOCOPT_TYPE "$_tc_k" _tc_t
        if [ "$_tc_t" = list ]; then
            data.map.get DOCOPT "$_tc_k,#" _tc_c
            data.array.append _tc_lines "$_tc_k,#	list	$_tc_c"
            _tc_j=0
            while [ "$_tc_j" -lt "$_tc_c" ]; do
                data.map.get DOCOPT "$_tc_k,$_tc_j" _tc_v
                data.array.append _tc_lines "$_tc_k,$_tc_j	list	$_tc_v"
                _tc_j=$((_tc_j + 1))
            done
        else
            data.map.get DOCOPT "$_tc_k" _tc_v
            data.array.append _tc_lines "$_tc_k	$_tc_t	$_tc_v"
        fi
        _tc_i=$((_tc_i + 1))
    done
    data.array.sort _tc_lines
    data.array.join _tc_lines "$TC_NL" _tc_got
    [ "$_tc_got" = "$_tc_exp" ] || TC_FAILS="$TC_FAILS $_tc_n"
}

test_python_docopt_testcases() {
    TC_FAILS='' TC_NL='
'
    tc_all
    assert_eq "" "$TC_FAILS" "failing cases (the N of tc N in _testcases.sh)"
}

test_docopt_ng_extra_cases() {
    TC_FAILS='' TC_NL='
'
    tc_extra
    assert_eq "" "$TC_FAILS" "failing cases (the N of tc N in _extracases.sh)"
}
