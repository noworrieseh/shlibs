# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.bsdstat

setup() {
    printf 'hello' > f; chmod 4755 f
    : > e
    ln -s f l
    mkdir d
}

# the formatting path, forced on any system, against the real BSD stat where there is one
test_formats_like_bsd_stat() {
    command stat -f %z /dev/null >/dev/null 2>&1 || return 0
    fmt='%z %p %Hp %Mp %Lp %OLp %Sp %HT %T %u %Su %g %Sg %l %i %d %k %b [%Y] %N %m %a %c %%'
    want=$(command stat -f "$fmt" f e l d)
    got=$(__SHLIBS_STAT_RENDER=1 cmd.bsdstat -f "$fmt" f e l d)
    assert_eq "$want" "$got"
    want=$(command stat -L -f '%z %HT' l)
    got=$(__SHLIBS_STAT_RENDER=1 cmd.bsdstat -L -f '%z %HT' l)
    assert_eq "$want" "$got" "-L"
    want=$(command stat -t '%Y-%m-%d' -f '%Sm' f)
    got=$(__SHLIBS_STAT_RENDER=1 cmd.bsdstat -t '%Y-%m-%d' -f '%Sm' f)
    assert_eq "$want" "$got" "-t"
}

test_no_newline_and_var() {
    __SHLIBS_STAT_RENDER=1 cmd.bsdstat --var v -n -f '%z' f
    assert_eq 5 "$v"
}

test_unsupported_and_missing() {
    run '__SHLIBS_STAT_RENDER=1 cmd.bsdstat f'
    assert_eq 2 "$RC"
    run "__SHLIBS_STAT_RENDER=1 cmd.bsdstat -f '%10z' f"
    assert_eq 2 "$RC"
    run '__SHLIBS_STAT_RENDER=1 cmd.bsdstat -f %z nosuch f'
    assert_eq 1 "$RC"
    assert_eq 5 "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50000 20 '__SHLIBS_STAT_RENDER=1 cmd.bsdstat --var v -f "%z %Sp" f'
}
