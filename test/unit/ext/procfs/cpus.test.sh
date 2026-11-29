# import: ext.procfs.cpus

test_agrees_with_the_file() {
    ext.procfs.avail || return 0
    ext.procfs.cpus v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(grep -c '^processor' /proc/cpuinfo)" "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.procfs.cpus; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    ext.procfs.avail || return 0
    assert_perf 12000 30 'ext.procfs.cpus t'
}
