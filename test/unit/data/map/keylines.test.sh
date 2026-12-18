# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

test_one_per_line() {
    data.map.global M; data.map.set M a 1; data.map.set M 'b*' 2; data.map.set M c 3
    data.map.keylines M k; assert_eq 0 $?
    assert_eq 'a b* c ' "$(printf '%s' "$k" | LC_ALL=C sort | tr '\n' ' ')"
    n=0; while IFS= read -r x; do n=$((n + 1)); done <<EOT
$k
EOT
    assert_eq 4 "$n" "three lines, each ended by a newline (the here-document adds one)"
}
test_keys_with_spaces_and_globs() {
    data.map.global M
    data.map.set M 'a b' 1
    data.map.set M '*' 2
    data.map.keylines M k
    assert_contains "$k" "a b
"
    assert_contains "$k" "*
"
}

test_empty() { data.map.global E; data.map.keylines E k; assert_eq '' "$k"; }
test_bad() {
    assert_rc 2 'data.map.keylines nomap k'
    data.map.global M
    assert_rc 2 "data.map.keylines M 'bad name'"
    assert_rc 2 'data.map.keylines M'
}

test_perf() {
    data.map.global P; for i in 1 2 3 4 5 6 7 8; do data.map.set P "k$i" v; done
    case $TEST_SHELL in dash|bash3) _budget=3000 ;; *) _budget=300 ;; esac
    assert_perf "$_budget" 50 'data.map.keylines P k' 'eight keys'
}
