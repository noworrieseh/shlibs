# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.calcsize

test_sizes() {
    for c in 'x 1' 'c 1' 'b 1' 'B 1' '? 1' 'h 2' 'H 2' 'i 4' 'I 4' 'l 4' 'L 4' 'q 8' 'Q 8'; do
        data.bytes.calcsize "${c% *}" n; assert_eq "${c#* }" "$n" "[$c]"
    done
}
test_counts_strings_and_order() { data.bytes.calcsize '<2H 4s x Q' n; assert_eq 17 "$n"; data.bytes.calcsize '>10s' n; assert_eq 10 "$n"; data.bytes.calcsize '=0s3x' n; assert_eq 3 "$n"; }
test_empty_format() { data.bytes.calcsize '' n; assert_eq 0 "$n"; data.bytes.calcsize '<' n; assert_eq 0 "$n"; }
test_bad_formats() { for f in z 2 '<H y' '%d'; do assert_rc 2 "data.bytes.calcsize '$f'" "[$f]"; done; assert_rc 2 "data.bytes.calcsize"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 500 "data.bytes.calcsize '<HHI4sQ' n"; }
