# import: shlibs.log

test_import_makes_the_module_available() {
    assert_rc 1 'shlibs.hasmodule sys.os'
    shlibs.import sys.os
    assert_ok 'shlibs.hasmodule sys.os'
}

test_import_a_whole_library() {
    shlibs.import env
    assert_ok 'shlibs.hasmodule env.isbash'
    assert_ok 'shlibs.hasmodule env.iszsh'
}

test_import_several_at_once() {
    shlibs.import sys.os sys.nproc
    assert_ok 'shlibs.hasmodule sys.os'
    assert_ok 'shlibs.hasmodule sys.nproc'
}

test_importing_twice_is_harmless() {
    shlibs.import sys.os
    run 'shlibs.import sys.os'
    assert_eq 0 "$RC"
    assert_ok 'shlibs.hasmodule sys.os'
}

test_unknown_library_reports_failure() {
    xfail_on "all" "import returns 0 even when the library does not exist"
    assert_fails 'shlibs.import no.such.library'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    shlibs.import str.upper
    assert_perf 2500 50 'shlibs.import str.upper' 're-import a module'
}
