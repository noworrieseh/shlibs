# import: shlibs.pwd

test_prints_the_physical_directory() {
    mkdir real; ln -s real link; cd link
    assert_out "$(pwd -P)" 'shlibs.pwd'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'shlibs.pwd'
}
