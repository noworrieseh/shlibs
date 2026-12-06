# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.same

test_same() {
    : > f; ln -s f l; ln f h; mkdir d
    assert_ok "fs.file.same f l"
    assert_ok "fs.file.same f h"
    assert_ok "fs.file.same d ./d/"
    assert_fails "fs.file.same f d"
}

test_missing() {
    : > f
    assert_fails "fs.file.same f nosuch"
    assert_rc 2 "fs.file.same f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f; ln -s f l
    assert_perf 100 500 'fs.file.same f l'
}
