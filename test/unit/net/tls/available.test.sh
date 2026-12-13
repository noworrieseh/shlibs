# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.available
# import: ext.tcp.avail

# the shell TLS engine runs in bash (3.2 included), zsh, ksh93 and sh (with nc, ncat or socat)
test_available() {
    assert_rc 0 net.tls.available
}

test_an_explicit_tool_replaces_the_ext_connect_order() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nexit 0\n' > "$TEST_DIR/bin/socat"
    chmod +x "$TEST_DIR/bin/socat"
    local SHLIBS_CFG_net_tcp_tool=socat SHLIBS_CFG_ext_tcp_connect=nc
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail; _base=$?
    net.tls.available; _rc=$?
    PATH=$_p
    assert_eq 1 "$_base" 'only socat is installed, but ext.tcp.connect asks for nc'
    assert_eq 0 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 20 "net.tls.available"; }
