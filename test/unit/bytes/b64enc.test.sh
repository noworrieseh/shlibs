# import: bytes.b64enc
# import: bytes.fromstr
# import: bytes.read
# import: array

enc() { bytes.fromstr "$1" A; bytes.b64enc A v; assert_eq "$2" "$v" "[$1]"; }
test_rfc4648_vectors() { enc '' ''; enc f Zg==; enc fo Zm8=; enc foo Zm9v; enc foob Zm9vYg==; enc fooba Zm9vYmE=; enc foobar Zm9vYmFy; }
test_binary() { array.declare A 0 255 254 0; bytes.b64enc A v; assert_eq AP/+AA== "$v"; }
test_matches_base64() { head -c 100 /dev/urandom >rnd; want=$(base64 <rnd | tr -d '\n'); bytes.read rnd A; bytes.b64enc A v; assert_eq "$want" "$v"; }
test_bad_arguments() { array.declare B 300; assert_rc 2 "bytes.b64enc B"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 12 bytes: about 500 us
    array.declare A 1 2 3 4 5 6 7 8 9 10 11 12
    assert_perf 2500 200 "bytes.b64enc A v"
}
