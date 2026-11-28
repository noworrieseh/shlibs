# import: ext.tcp.wholesecs

test_rounds_up() {
    for _x in '0:0' '1:1' '3:3' '2.5:3' '2.0:2' '0.2:1' '0.0:0' '.5:1' '3.:3' '007:7' '10.001:11'; do
        _in=${_x%%:*}
        __ext_tcp_wholesecs "$_in" v; _rc=$?
        assert_eq 0 "$_rc" "$_in"
        assert_eq "${_x#*:}" "$v" "$_in"
    done
}

test_not_a_decimal_is_status_2() {
    for _in in '' . x 1.2.3 -1 1e3 '1 2'; do
        __ext_tcp_wholesecs "$_in" v; _rc=$?
        assert_eq 2 "$_rc" "[$_in]"
    done
    __ext_tcp_wholesecs 1 'bad name'; assert_eq 2 "$?"
    __ext_tcp_wholesecs 1; assert_eq 2 "$?"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 200 200 '__ext_tcp_wholesecs 2.5 t'
}
