# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.gnustat

setup() {
    printf 'hello' > f; chmod 4755 f
    : > e
    ln -s f l
    mkdir d
}

# _octal rwxr-xr-x: the octal mode of nine rwx characters (no special bits).
_octal() {
    printf '%s' "$1" | awk '{ for (i = 0; i < 3; i++) { v = 0
        if (substr($0, i * 3 + 1, 1) == "r") v += 4
        if (substr($0, i * 3 + 2, 1) == "w") v += 2
        if (substr($0, i * 3 + 3, 1) == "x") v += 1
        printf "%d", v } }'
}

# the formatting path, forced on any system
test_formats() {
    OUT=$(__SHLIBS_STAT_RENDER=1 cmd.gnustat -c '%s %a %A %F %n %N %f %h' f e l d)
    # a symlink has no mode of its own to choose: macOS gives it 755 from the umask, Linux always 777
    _la=$(ls -ld l | cut -c1-10); _lm=$(_octal "${_la#?}")
    _lh=$(awk -v m="$_lm" 'BEGIN { printf "%x", 40960 + substr(m, 1, 1) * 64 + substr(m, 2, 1) * 8 + substr(m, 3, 1) }')
    assert_eq "5 4755 -rwsr-xr-x regular file f 'f' 89ed 1
0 644 -rw-r--r-- regular empty file e 'e' 81a4 1
1 $_lm $_la symbolic link l 'l' -> 'f' $_lh 1
$(__SHLIBS_STAT_RENDER=1 cmd.gnustat -c '%s' d) 755 drwxr-xr-x directory d 'd' 41ed $(__SHLIBS_STAT_RENDER=1 cmd.gnustat -c '%h' d)" "$OUT"
}

test_fields_agree_with_file_statfield() {
    __SHLIBS_STAT_RENDER=1 cmd.gnustat --var v -c '%s %Y %u %g' f
    file_size=$(ls -ln f | awk '{print $5}')
    assert_eq "$file_size" "${v%% *}"
}

test_printf_and_quoting() {
    : > "it's"
    assert_eq "$(printf 'f\t5\ne\t0')" "$(__SHLIBS_STAT_RENDER=1 cmd.gnustat --printf '%n\t%s\n' f e)"
    assert_eq "'it'\\''s'" "$(__SHLIBS_STAT_RENDER=1 cmd.gnustat -c %N "it's")"
    assert_eq 'regular file' "$(__SHLIBS_STAT_RENDER=1 cmd.gnustat -L -c '%F' l)"
}

test_unsupported_and_missing() {
    run '__SHLIBS_STAT_RENDER=1 cmd.gnustat f'
    assert_eq 2 "$RC"
    run '__SHLIBS_STAT_RENDER=1 cmd.gnustat -c %y f'
    assert_eq 2 "$RC"
    run '__SHLIBS_STAT_RENDER=1 cmd.gnustat -c %s nosuch f'
    assert_eq 1 "$RC"
    assert_eq 5 "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50000 20 '__SHLIBS_STAT_RENDER=1 cmd.gnustat --var v -c "%s %A" f'
}
