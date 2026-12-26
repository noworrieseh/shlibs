# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.addpath

test_prepends() {
    old=$PATH
    shell.addpath /shlibs-test/bin
    assert_eq "/shlibs-test/bin:$old" "$PATH"
}

test_existing_entry_is_moved() {
    PATH=/usr/bin:/bin
    shell.addpath /bin
    assert_eq /bin:/usr/bin "$PATH"
}

test_dir_with_spaces() {
    PATH=/usr/bin:/bin
    shell.addpath '/a b'
    assert_eq '/a b:/usr/bin:/bin' "$PATH"
}

test_child_sees_it() {
    shell.addpath /shlibs-test/bin
    assert_contains "$(/bin/sh -c 'printf %s "$PATH"')" /shlibs-test/bin:
}

test_bad_arguments() {
    old=$PATH
    assert_rc 2 "shell.addpath"
    assert_rc 2 "shell.addpath ''"
    assert_rc 2 "shell.addpath /a /b"
    assert_eq "$old" "$PATH"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    saved=$PATH
    assert_perf 1000 500 'PATH=$saved; shell.addpath /usr/bin'
}
