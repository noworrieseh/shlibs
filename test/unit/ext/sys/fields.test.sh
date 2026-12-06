# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys

# All 26 system-information questions, shared by the settings, the provider aliases and this test.
_dmi_fields='bios_vendor bios_version bios_release_date bios_revision firmware_revision system_manufacturer system_product_name system_version system_serial_number system_uuid system_sku_number system_family baseboard_manufacturer baseboard_product_name baseboard_version baseboard_serial_number baseboard_asset_tag chassis_manufacturer chassis_type chassis_version chassis_serial_number chassis_asset_tag processor_family processor_manufacturer processor_version processor_frequency'

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _pin FIELD: ask one tool for one field.  The assignment is not `local`: it must reach the topic function.
_pin() { eval "SHLIBS_CFG_ext_sys_$1=dmidecode"; }

teardown() {
    _rest=$_dmi_fields
    while [ -n "$_rest" ]; do
        _f=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        unset "SHLIBS_CFG_ext_sys_$_f"
    done
}

test_every_field_asks_dmidecode_with_its_own_keyword() {
    _stub_tool dmidecode 'printf "# notice\n%s\nsecond\n" "$1 $2"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _rest=$_dmi_fields
    while [ -n "$_rest" ]; do
        _f=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _pin "$_f"
        _k=$(printf '%s' "$_f" | tr '_' '-')
        eval "ext.sys.$_f v"
        assert_eq 0 "$?"
        assert_eq "-s $_k" "$v"
    done
    PATH=$_p
}

test_the_value_is_printed_without_an_outvar() {
    _stub_tool dmidecode 'printf "ACME Inc.\n"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _pin system_manufacturer
    _o=$(ext.sys.system_manufacturer)
    PATH=$_p
    assert_eq 'ACME Inc.' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool dmidecode 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    local SHLIBS_CFG_ext_sys_bios_vendor='bad tool'
    ext.sys.system_manufacturer 1bad; _a=$?
    ext.sys.system_product_name v extra; _b=$?
    ext.sys.bios_vendor t; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/dmidecode.ran" ] || fail "dmidecode was started for a bad argument or setting"
}

test_status_1_when_a_provider_ran_and_said_no() {
    _stub_tool kenv 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    SHLIBS_CFG_ext_sys_system_manufacturer=kenv
    v=old
    ext.sys.system_manufacturer v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_3_when_no_provider_can_answer() {
    _stub_tool dmidecode 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/empty
    _pin bios_vendor
    v=old
    ext.sys.bios_vendor v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _stub_tool dmidecode 'echo ACME'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _pin system_manufacturer
    assert_perf 12000 30 'ext.sys.system_manufacturer t'
    PATH=$_p
}
