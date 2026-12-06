# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in / . .. a a/b /a/b/ 'with space' 'a//b' '-' 'x=y' "$(printf 'a\nb')"; do
        assert_ok "validate.path '$s'" "[$s]"
    done
}

test_a_name_of_255_bytes() {
    n=; i=0; while [ "$i" -lt 255 ]; do n=${n}x; i=$((i + 1)); done
    assert_ok "validate.path '/tmp/$n'" '255 bytes'
    assert_fails "validate.path '/tmp/${n}x'" '256 bytes'
}

# a component is measured in bytes: 128 two-byte characters are 256 bytes
test_bytes_not_characters() {
    e=$(printf '\303\251'); n=; i=0; while [ "$i" -lt 128 ]; do n=$n$e; i=$((i + 1)); done
    assert_fails "validate.path '$n'" '128 x é'
}

test_does_not_look_at_the_file_system() {
    assert_ok "validate.path /nonexistent/dir/file"
}

test_rejects() { assert_fails "validate.path ''"; }

test_args() {
    assert_rc 2 'validate.path'
    assert_rc 2 'validate.path a b'
}

test_perf() { assert_perf 100 500 'validate.path /usr/local/share/file.txt'; }
