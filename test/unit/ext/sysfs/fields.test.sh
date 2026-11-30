# import: ext.sysfs

setup() {
    mkdir -p "$TEST_DIR/dmi"
    printf 'ACME Corp\n' > "$TEST_DIR/dmi/sys_vendor"
    printf 'Box 9000\n' > "$TEST_DIR/dmi/product_name"
    printf '07/01/2020\n' > "$TEST_DIR/dmi/bios_date"
    : > "$TEST_DIR/dmi/bios_vendor"
    printf 'secret\n' > "$TEST_DIR/dmi/product_serial"; chmod 000 "$TEST_DIR/dmi/product_serial"
    __ext_sysfs_dmi=$TEST_DIR/dmi
}
teardown() { unset __ext_sysfs_dmi; chmod 600 "$TEST_DIR/dmi/product_serial" 2>/dev/null; }

test_semantic_fields_map_to_their_files() {
    ext.sysfs.system_manufacturer _o; _a=$?
    assert_eq 0 "$_a"; assert_eq 'ACME Corp' "$_o"
    ext.sysfs.system_product_name _o
    assert_eq 'Box 9000' "$_o"
    ext.sysfs.bios_release_date _o
    assert_eq '07/01/2020' "$_o"
}

test_an_empty_file_is_status_1() {
    _o=stale
    ext.sysfs.bios_vendor _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_missing_file_is_status_1() {
    ext.sysfs.chassis_serial_number _o; _a=$?
    assert_eq 1 "$_a"; assert_eq '' "$_o"
}

test_a_file_the_caller_cannot_read_is_status_1() {
    [ "$(id -u)" != 0 ] || return 0
    _o=stale
    ext.sysfs.system_serial_number _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_field_sysfs_does_not_hold_is_status_2() {
    # Only semantic fields sysfs can answer have aliases; the internal helper still reports 2.
    _o=stale
    __ext_sysfs_dmi chassis_type _o; _a=$?
    __ext_sysfs_dmi not_a_field _o; _b=$?
    assert_eq 22 "$_a$_b"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments() {
    ext.sysfs.system_manufacturer v extra; _a=$?
    ext.sysfs.bios_vendor 1bad; _b=$?
    __ext_sysfs_dmi system_manufacturer v extra extra2; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

test_perf() {
    assert_perf 3000 30 'ext.sysfs.system_manufacturer _o'
}
