# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.b64enc
# import: data.bytes.fromstr
# import: data.bytes.read
# import: data.array

enc() { data.array.isarray A || data.array.global A; data.bytes.fromstr "$1" A; data.bytes.b64enc A v; assert_eq "$2" "$v" "[$1]"; }
test_rfc4648_vectors() { enc '' ''; enc f Zg==; enc fo Zm8=; enc foo Zm9v; enc foob Zm9vYg==; enc fooba Zm9vYmE=; enc foobar Zm9vYmFy; }
test_binary() { data.array.declare A 0 255 254 0; data.bytes.b64enc A v; assert_eq AP/+AA== "$v"; }
test_matches_base64() { data.array.global A; head -c 100 /dev/urandom >rnd; want=$(base64 <rnd | tr -d '\n'); data.bytes.read rnd A; data.bytes.b64enc A v; assert_eq "$want" "$v"; }
test_bad_arguments() { data.array.declare B 300; assert_rc 2 "data.bytes.b64enc B"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 12 bytes: about 500 us
    data.array.declare A 1 2 3 4 5 6 7 8 9 10 11 12
    assert_perf 2500 200 "data.bytes.b64enc A v"
}
