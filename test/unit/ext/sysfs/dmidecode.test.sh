# import: ext.sysfs.dmidecode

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

test_keywords_map_to_their_files() {
    ext.sysfs.dmidecode system-manufacturer _o; _a=$?
    assert_eq 0 "$_a"; assert_eq 'ACME Corp' "$_o"
    ext.sysfs.dmidecode system-product-name _o
    assert_eq 'Box 9000' "$_o"
    ext.sysfs.dmidecode bios-release-date _o
    assert_eq '07/01/2020' "$_o"
}

test_an_empty_file_is_status_1() {
    _o=stale
    ext.sysfs.dmidecode bios-vendor _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_missing_file_is_status_1() {
    ext.sysfs.dmidecode chassis-vendor _o; _a=$?
    ext.sysfs.dmidecode chassis-manufacturer _o; _b=$?
    assert_eq 1 "$_a"; assert_eq 1 "$_b"
}

test_a_file_the_caller_cannot_read_is_status_1() {
    [ "$(id -u)" != 0 ] || return 0
    _o=stale
    ext.sysfs.dmidecode system-serial-number _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_keyword_without_a_file_is_status_1() {
    ext.sysfs.dmidecode chassis-type _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.sysfs.dmidecode system-manufacturer; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.sysfs.dmidecode system-manufacturer _o'
}
