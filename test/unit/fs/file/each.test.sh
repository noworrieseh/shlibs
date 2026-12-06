# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.each
# import: str.upper

collect() { got="${got}[$1]"; }
tagged() { got="$got<$1:$2>"; }
stop_at_b() { [ "$1" != b ] || return 7; got="$got$1"; }

test_each_line_in_order() {
    printf 'a\n\n c \nlast' > f
    got=
    fs.file.each f collect
    assert_eq '[a][][ c ][last]' "$got"
}

test_extra_arguments_come_first() {
    printf 'x\ny\n' > f
    got=
    fs.file.each f tagged T
    assert_eq '<T:x><T:y>' "$got"
}

test_nonzero_status_stops() {
    printf 'a\nb\nc\n' > f
    got=
    fs.file.each f stop_at_b
    assert_eq 7 $?
    assert_eq a "$got"
}

test_shlibs_name_is_resolved() {
    printf 'ab\n' > f
    run 'fs.file.each f str.upper'
    assert_eq AB "$OUTL"
}

test_func_reads_the_callers_stdin() {
    printf '1\n2\n' > f
    reader() { IFS= read -r x; got="$got$1=$x;"; }
    got=
    fs.file.each f reader <<'EOF'
first
second
EOF
    assert_eq '1=first;2=second;' "$got"
}

test_nested() {
    printf 'o1\no2\n' > outer; printf 'i\n' > inner
    inner_cb() { got="$got$1"; }
    outer_cb() { got="$got($1"; fs.file.each inner inner_cb; got="$got)"; }
    got=
    fs.file.each outer outer_cb
    assert_eq '(o1i)(o2i)' "$got"
}

test_failures() {
    assert_rc 1 "fs.file.each nosuch collect"
    : > f
    assert_rc 2 "fs.file.each f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    noop() { :; }
    i=0; while [ $i -lt 20 ]; do printf 'line %s\n' $i; i=$((i + 1)); done > f
    assert_perf 2500 100 'fs.file.each f noop'
}
