# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array.local
# import: data.array.fill
# import: data.array.sort
# import: str.lt
# import: str.squote
# import: shlibs.printf
# import: data.map.local
# import: data.map.set
# import: json.parse
# import: json.dump
# import: json.free
# import: is.path
# import: data.bytes.fromstr
# import: data.bytes.read
# import: data.bytes.random
# import: io.fd.copy
# import: io.fd.readwords
# import: cmd.cat
# import: cmd.head
# import: cmd.tail
# import: cmd.wc

# A function that works in the C locale leaves the caller's locale as it was, for the text too: bash
# 3.2.0 puts a local LC_ALL back as a variable only.  Each check compares ${#x} before and after
# (5 in a shell that counts characters, 6 in one that counts bytes).
setup() { LC_ALL=en_US.UTF-8; x=héllo; n=${#x}; printf '%s\n' "$x" >"$TEST_TMP/f"; }
teardown() { unset LC_ALL; }

kept() { assert_eq "$n" "${#x}" "characters counted after $1"; LC_ALL=en_US.UTF-8; }

test_text() {
    data.array.local A; data.array.fill A b a
    data.array.sort A; kept data.array.sort
    str.lt a b; kept str.lt
    assert_rc 1 'str.lt b a'
    str.squote "$x" v; kept str.squote
    shlibs.printf v '%s' "$x"; kept shlibs.printf
    assert_rc 2 'shlibs.printf 1bad %s x'; kept 'shlibs.printf, bad name'
}

test_maps_and_json() {
    data.map.local M; data.map.set M "$x" 1; kept data.map.set
    json.parse D '{"s":"héllo"}'; kept json.parse
    json.dump D . v; kept json.dump
    json.free D
}

test_bytes() {
    is.path "$x"; kept is.path
    data.array.local B
    data.bytes.fromstr "$x" B; kept data.bytes.fromstr
    data.bytes.read "$TEST_TMP/f" B; kept data.bytes.read
    data.bytes.random 4 B; kept data.bytes.random
    io.fd.copy 3 2 3<"$TEST_TMP/f" >/dev/null; kept io.fd.copy
    io.fd.readwords 3 2 v 3<"$TEST_TMP/f"; kept io.fd.readwords
}

test_cmd() {
    cmd.cat "$TEST_TMP/f" >/dev/null; kept cmd.cat
    cmd.head -n 1 "$TEST_TMP/f" >/dev/null; kept cmd.head
    cmd.tail -n 1 "$TEST_TMP/f" >/dev/null; kept cmd.tail
    cmd.wc -c "$TEST_TMP/f" >/dev/null; kept cmd.wc
}
