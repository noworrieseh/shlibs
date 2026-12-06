# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.b64dec
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

dec() { data.array.isarray A || data.array.global A; data.bytes.b64dec "$1" A; assert_eq "$2" "$(contents A)" "[$1]"; }
test_rfc4648_vectors() { dec '' ''; dec Zg== "102|"; dec Zm8= "102|111|"; dec Zm9v "102|111|111|"; dec Zm9vYmFy "102|111|111|98|97|114|"; }
test_binary_and_white_space() { dec 'AP/+
AA==' "0|255|254|0|"; }
test_invalid() {
    data.array.declare A keep
    for t in Zg Zg= 'Zg=a' '=Zg=' 'Zm9v====' 'Zg==Zg==' 'Z*g=' 'Zm9'; do assert_rc 1 "data.bytes.b64dec '$t' A" "[$t]"; done
    assert_eq "keep|" "$(contents A)"
}
test_bad_arguments() { assert_rc 2 "data.bytes.b64dec Zg=="; assert_rc 2 "data.bytes.b64dec Zg== 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { data.array.global A; assert_perf 1000 200 "data.bytes.b64dec AQIDBAUGBwgJCgsM A"; }
