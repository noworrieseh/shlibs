# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting.lib
# import: ext.time
# import: ext.bytes
# import: ext.tcp
# import: ext.fs
# import: ext.proc
# import: ext.sys
# import: ext.text
# import: ext.tls

# Every wrapper's tool order is a setting, and a bad value is rejected before a tool is looked up.

_dmi_fields='bios_vendor bios_version bios_release_date bios_revision firmware_revision system_manufacturer system_product_name system_version system_serial_number system_uuid system_sku_number system_family baseboard_manufacturer baseboard_product_name baseboard_version baseboard_serial_number baseboard_asset_tag chassis_manufacturer chassis_type chassis_version chassis_serial_number chassis_asset_tag processor_family processor_manufacturer processor_version processor_frequency'

test_every_topic_order_is_declared() {
    _s=$(setting.lib ext) || fail 'no ext settings were declared'
    for _k in \
        ext.time.now_sec ext.time.now_millis ext.time.now_micro ext.time.format ext.time.epoch \
        ext.time.isdst ext.time.monotonic ext.time.parse ext.time.parse_iso \
        ext.bytes.dump ext.bytes.read ext.bytes.copy ext.bytes.random \
        ext.tcp.connect ext.tcp.connect_h ext.tcp.forward \
        ext.fs.remove ext.fs.move ext.fs.copy ext.fs.mkdir ext.fs.rmdir ext.fs.chmod ext.fs.touch ext.fs.settimes \
        ext.fs.mkfifo ext.fs.cat ext.fs.readlink ext.fs.size ext.fs.mtime ext.fs.atime ext.fs.ctime \
        ext.fs.mode ext.fs.uid ext.fs.gid ext.fs.nlink ext.fs.file_info ext.fs.paths \
        ext.proc.sleep ext.proc.sleepbg ext.proc.exists ext.proc.comm ext.proc.state ext.proc.children \
        ext.proc.watchdog ext.proc.supervise \
        ext.sys.system_name ext.sys.machine ext.sys.node_name ext.sys.release ext.sys.long_bit \
        ext.sys.uid ext.sys.username ext.sys.cpus ext.sys.endian \
        ext.text.groups ext.text.resub ext.text.match ext.text.case ext.text.sort ext.text.lt ext.text.tagsplit \
        ext.tls
    do
        case $_s in *"$_k="*) ;; *) fail "no setting for $_k" ;; esac
    done
    _rest=$_dmi_fields
    while [ -n "$_rest" ]; do
        _f=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        case $_s in *"ext.sys.$_f="*) ;; *) fail "no setting for ext.sys.$_f" ;; esac
    done
}

_record() { _rcs=$_rcs$?; _expected=2$_expected; }

test_a_bad_setting_is_status_2_and_starts_nothing() {
    local SHLIBS_CFG_ext_time_now_sec='bad tool' SHLIBS_CFG_ext_time_now_millis='bad tool'
    local SHLIBS_CFG_ext_time_now_micro='bad tool' SHLIBS_CFG_ext_time_format='bad tool'
    local SHLIBS_CFG_ext_time_epoch='bad tool' SHLIBS_CFG_ext_time_isdst='bad tool'
    local SHLIBS_CFG_ext_time_monotonic='bad tool' SHLIBS_CFG_ext_time_parse='bad tool'
    local SHLIBS_CFG_ext_time_parse_iso='bad tool'
    local SHLIBS_CFG_ext_bytes_dump='bad tool' SHLIBS_CFG_ext_bytes_read='bad tool'
    local SHLIBS_CFG_ext_bytes_copy='bad tool' SHLIBS_CFG_ext_bytes_random='bad tool'
    local SHLIBS_CFG_ext_tcp_connect='bad tool' SHLIBS_CFG_ext_tcp_connect_h='bad tool'
    local SHLIBS_CFG_ext_tcp_forward='bad tool'
    local SHLIBS_CFG_ext_fs_remove='bad tool' SHLIBS_CFG_ext_fs_move='bad tool'
    local SHLIBS_CFG_ext_fs_copy='bad tool' SHLIBS_CFG_ext_fs_mkdir='bad tool'
    local SHLIBS_CFG_ext_fs_rmdir='bad tool' SHLIBS_CFG_ext_fs_chmod='bad tool'
    local SHLIBS_CFG_ext_fs_touch='bad tool' SHLIBS_CFG_ext_fs_settimes='bad tool' SHLIBS_CFG_ext_fs_mkfifo='bad tool'
    local SHLIBS_CFG_ext_fs_cat='bad tool' SHLIBS_CFG_ext_fs_readlink='bad tool'
    local SHLIBS_CFG_ext_fs_size='bad tool' SHLIBS_CFG_ext_fs_mtime='bad tool'
    local SHLIBS_CFG_ext_fs_atime='bad tool' SHLIBS_CFG_ext_fs_ctime='bad tool'
    local SHLIBS_CFG_ext_fs_mode='bad tool' SHLIBS_CFG_ext_fs_uid='bad tool'
    local SHLIBS_CFG_ext_fs_gid='bad tool' SHLIBS_CFG_ext_fs_nlink='bad tool'
    local SHLIBS_CFG_ext_fs_file_info='bad tool' SHLIBS_CFG_ext_fs_paths='bad tool'
    local SHLIBS_CFG_ext_proc_sleep='bad tool' SHLIBS_CFG_ext_proc_sleepbg='bad tool'
    local SHLIBS_CFG_ext_proc_exists='bad tool' SHLIBS_CFG_ext_proc_comm='bad tool'
    local SHLIBS_CFG_ext_proc_state='bad tool' SHLIBS_CFG_ext_proc_children='bad tool'
    local SHLIBS_CFG_ext_proc_watchdog='bad tool' SHLIBS_CFG_ext_proc_supervise='bad tool'
    local SHLIBS_CFG_ext_sys_system_name='bad tool' SHLIBS_CFG_ext_sys_machine='bad tool'
    local SHLIBS_CFG_ext_sys_node_name='bad tool' SHLIBS_CFG_ext_sys_release='bad tool'
    local SHLIBS_CFG_ext_sys_long_bit='bad tool' SHLIBS_CFG_ext_sys_uid='bad tool'
    local SHLIBS_CFG_ext_sys_username='bad tool' SHLIBS_CFG_ext_sys_cpus='bad tool'
    local SHLIBS_CFG_ext_sys_endian='bad tool'
    local SHLIBS_CFG_ext_sys_bios_vendor='bad tool' SHLIBS_CFG_ext_sys_bios_version='bad tool'
    local SHLIBS_CFG_ext_sys_bios_release_date='bad tool' SHLIBS_CFG_ext_sys_bios_revision='bad tool'
    local SHLIBS_CFG_ext_sys_firmware_revision='bad tool' SHLIBS_CFG_ext_sys_system_manufacturer='bad tool'
    local SHLIBS_CFG_ext_sys_system_product_name='bad tool' SHLIBS_CFG_ext_sys_system_version='bad tool'
    local SHLIBS_CFG_ext_sys_system_serial_number='bad tool' SHLIBS_CFG_ext_sys_system_uuid='bad tool'
    local SHLIBS_CFG_ext_sys_system_sku_number='bad tool' SHLIBS_CFG_ext_sys_system_family='bad tool'
    local SHLIBS_CFG_ext_sys_baseboard_manufacturer='bad tool' SHLIBS_CFG_ext_sys_baseboard_product_name='bad tool'
    local SHLIBS_CFG_ext_sys_baseboard_version='bad tool' SHLIBS_CFG_ext_sys_baseboard_serial_number='bad tool'
    local SHLIBS_CFG_ext_sys_baseboard_asset_tag='bad tool' SHLIBS_CFG_ext_sys_chassis_manufacturer='bad tool'
    local SHLIBS_CFG_ext_sys_chassis_type='bad tool' SHLIBS_CFG_ext_sys_chassis_version='bad tool'
    local SHLIBS_CFG_ext_sys_chassis_serial_number='bad tool' SHLIBS_CFG_ext_sys_chassis_asset_tag='bad tool'
    local SHLIBS_CFG_ext_sys_processor_family='bad tool' SHLIBS_CFG_ext_sys_processor_manufacturer='bad tool'
    local SHLIBS_CFG_ext_sys_processor_version='bad tool' SHLIBS_CFG_ext_sys_processor_frequency='bad tool'
    local SHLIBS_CFG_ext_text_groups='bad tool' SHLIBS_CFG_ext_text_resub='bad tool'
    local SHLIBS_CFG_ext_text_match='bad tool' SHLIBS_CFG_ext_text_case='bad tool'
    local SHLIBS_CFG_ext_text_sort='bad tool' SHLIBS_CFG_ext_text_lt='bad tool'
    local SHLIBS_CFG_ext_text_tagsplit='bad tool' SHLIBS_CFG_ext_tls='bad tool'

    mkdir -p "$TEST_DIR/empty"
    : > "$TEST_DIR/f"
    _rcs=
    _expected=
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.time.now t; _record
    ext.time.now_sec t; _record
    ext.time.now_millis t; _record
    ext.time.now_micro t; _record
    ext.time.format 1700000000 %Y t; _record
    ext.time.epoch 2023 1 1 0 0 0 t; _record
    ext.time.isdst 1700000000 t; _record
    ext.time.monotonic t; _record
    ext.time.parse 2023-01-01 %Y-%m-%d t; _record
    ext.time.parse_iso 2023-01-01T00:00:00Z t; _record
    ext.bytes.dump -f "$TEST_DIR/f" t; _record
    ext.bytes.read 1 t </dev/null; _record
    ext.bytes.copy 1 t </dev/null >"$TEST_DIR/out"; _record
    ext.bytes.random 1 t; _record
    ext.tcp.avail; _record
    ext.tcp.avail -H; _record
    ext.tcp.avail -F; _record
    ext.tcp.connect h 80 t; _record
    ext.tcp.connect -H h 80 t; _record
    ext.tcp.forward h 80 p q; _record
    ext.fs.remove "$TEST_DIR/f"; _record
    ext.fs.move "$TEST_DIR/a" "$TEST_DIR/b"; _record
    ext.fs.copy "$TEST_DIR/a" "$TEST_DIR/b"; _record
    ext.fs.mkdir "$TEST_DIR/d"; _record
    ext.fs.rmdir "$TEST_DIR/d"; _record
    ext.fs.chmod 644 "$TEST_DIR/f"; _record
    ext.fs.touch "$TEST_DIR/f"; _record
    ext.fs.settimes 1 2 "$TEST_DIR/f"; _record
    ext.fs.mkfifo "$TEST_DIR/p"; _record
    ext.fs.cat "$TEST_DIR/f" >"$TEST_DIR/out"; _record
    ext.fs.readlink "$TEST_DIR/f" t; _record
    ext.fs.size "$TEST_DIR/f" t; _record
    ext.fs.mtime "$TEST_DIR/f" t; _record
    ext.fs.atime "$TEST_DIR/f" t; _record
    ext.fs.ctime "$TEST_DIR/f" t; _record
    ext.fs.mode "$TEST_DIR/f" t; _record
    ext.fs.uid "$TEST_DIR/f" t; _record
    ext.fs.gid "$TEST_DIR/f" t; _record
    ext.fs.nlink "$TEST_DIR/f" t; _record
    ext.fs.file_info "$TEST_DIR/f" t; _record
    ext.fs.paths "$TEST_DIR" >"$TEST_DIR/out"; _record
    ext.proc.sleep 0; _record
    ext.proc.sleepbg 0 t; _record
    ext.proc.exists 1; _record
    ext.proc.comm 1 t; _record
    ext.proc.state 1 t; _record
    ext.proc.children 1 t; _record
    ( ext.proc.watchdog 0 "$TEST_DIR/flag" 1 ); _record
    ext.proc.supervise "$TEST_DIR/pre" 1 cat; _record
    ext.sys.system_name t; _record
    ext.sys.machine t; _record
    ext.sys.node_name t; _record
    ext.sys.release t; _record
    ext.sys.long_bit t; _record
    ext.sys.uid t; _record
    ext.sys.username t; _record
    ext.sys.cpus t; _record
    ext.sys.endian t; _record
    _rest=$_dmi_fields
    while [ -n "$_rest" ]; do
        _f=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        eval "ext.sys.$_f t"
        _record
    done
    ext.text.groups a a t; _record
    ext.text.resub a b a t; _record
    ext.text.match a a t; _record
    ext.text.case lower C a t; _record
    ext.text.sort <"$TEST_DIR/f" >"$TEST_DIR/out"; _record
    ext.text.lt a b; _record
    ext.text.tagsplit "$TEST_DIR/f"; _record
    ext.tls.avail; _record
    ext.tls.exchange a b c -k h 1; _record
    PATH=$_p
    assert_eq "$_expected" "$_rcs"
}

test_perf() {
    assert_perf 1000 500 'ext.order "date perl python3" "date perl python3" t'
}
