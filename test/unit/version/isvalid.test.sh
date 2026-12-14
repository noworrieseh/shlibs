# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version
# import: data.array

test_valid() {
    for v in 5 4.3 4.3.2 1.2.3.4 0 0.0.0 v1.2.3 V2 010.02 1.0.0-rc.1 1.0.0-alpha-1 2.0+20240101 \
             v1.2.3-beta.2+exp.sha.5114f85 1.0.0--x 123456789012345678901234.1; do
        assert_ok "version.isvalid '$v'"
    done
}

test_invalid() {
    for v in '' v . 1. .1 1..2 1.x a1 1.2a '1.2 ' ' 1.2' 1.0- 1.0+ 1.0-rc..1 1.0-rc. 1.0+a+b \
             '1.0-r_c' vv1 1,2 -1 +1 1.2.3-é; do
        assert_rc 1 "version.isvalid '$v'"
    done
}

test_wrong_arguments() {
    assert_rc 2 'version.isvalid'
    assert_rc 2 'version.isvalid 1 2'
}

# every function keeps its state in locals: calling them all adds no variable to the shell
_names() { (command set -o posix 2>/dev/null; set) | sed -n 's/^\([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' | sort; }

test_leaves_no_global_state() {
    data.array.global A
    data.array.declare L 1.10 1.9 2.0.0-rc.1
    _before=$(_names)
    version.isvalid 1.2.3-rc.1+b; version.issemver 1.02.3; version.compare 1.0.0-rc.1 1.0.0 R
    version.lt 1 2; version.atleast 4.3.2 5.0.0; version.between 4.5 4 5
    version.satisfies 4.5.1 '>=4.3 <5 || ^6 || 1 - 2.x || ~4.5'
    version.major v1.2.3 R; version.minor 1 R; version.patch 1.2.3.4 R
    version.prerelease 1.0-rc R; version.build 1.0+b R; version.core v1.0 R
    version.parts 1.2 A; version.normalize v4.03 R; version.bump 2.0.0-rc.1 major R
    version.sort -r L; version.max L R; version.min L R
    version.extract 'GNU bash, version 5.3.15(1)-release' R
    version.parse v1.2.3-rc+b M
    _after=$(_names)
    # what the calls were asked to create: R, the array A and the map M (and their variables in
    # the shells that emulate them)
    _new=$(printf '%s\n' "$_after" | grep -v -x -F "$_before" | grep -v -E '^(R|A|M|_before|A__.*|M__.*|__dag_.*|__dale_.*|__das_.*|__dmi_.*|__dmsf_.*)$')
    assert_eq '' "$_new"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 200 'version.isvalid 1.2.3-rc.1+b5'; }
