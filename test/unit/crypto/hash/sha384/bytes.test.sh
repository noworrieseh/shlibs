# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha384.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_vectors() {
    data.array.local I O
    data.array.clear I; crypto.hash.sha384.bytes I O
    assert_eq 38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b "$(hx O)"
    h 616263 I; crypto.hash.sha384.bytes I O
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx O)"
    # FIPS 180-4 two-block message: 112 bytes, so the padding spills into a second block
    h 61626364656667686263646566676869636465666768696a6465666768696a6b65666768696a6b6c666768696a6b6c6d6768696a6b6c6d6e68696a6b6c6d6e6f696a6b6c6d6e6f706a6b6c6d6e6f70716b6c6d6e6f7071726c6d6e6f707172736d6e6f70717273746e6f707172737475 I; crypto.hash.sha384.bytes I O
    assert_eq 09330c33f71147e83d192fc782cd1b4753111b173b3b05d22fa08086e3b0f712fcc7c71a557e2db966c3e9fa91746039 "$(hx O)"
    # 111 bytes: the longest message whose padding still fits in one block
    h 61626364656667686263646566676869636465666768696a6465666768696a6b65666768696a6b6c666768696a6b6c6d6768696a6b6c6d6e68696a6b6c6d6e6f696a6b6c6d6e6f706a6b6c6d6e6f70716b6c6d6e6f7071726c6d6e6f707172736d6e6f70717273746e6f7071727374 I; crypto.hash.sha384.bytes I O
    assert_eq 3f019199e040b6fafc102a7f935852885f32bc70f8bf276f8a069ffe143d11493225bbd501d3e652f0c0513e2392920b "$(hx O)"
    # IN and OUT may be the same array
    h 616263 I; crypto.hash.sha384.bytes I I
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$(hx I)"
}
# Deterministic random data at the 128-byte block boundaries (Python hashlib reference).
test_random_lengths() {
    data.array.global O
    h c4180cbf7ce07e3f77c2911c45c9e45d91dccafcf8cedecf8e8166965fff5ae5e376aaebca8a9d19980ced83a75079760edd2801863dca52ad8d84bbb956ef82687f39e40791631f673d73a6cacca625b94018a6312d8a107891973582594e98ac6ccc35fe68b175fbf101dba13e32fe673c39315483d0d6b8fe663c458195 I; crypto.hash.sha384.bytes I O
    assert_eq dbf8d9aebf42e003aa7bcf303fe811402fa8a12ec401c23a9cc25f2e1a7868ee042962704b9d0db6a2d43724e3365a88 "$(hx O)"
    h 328ec9884ab686570391c878a68f0f943c2e90789ceb03cad05dd3050d08dda330a75ca588c7e1b5ccdc59eb1dbe7e916be7c8e098f5eab587fcccad113b436a18c32feb6869b8ac3bbe203e72ee660a8fd7b29bb475189f7dc7e44a5cfed5ae22ed65b32ea8079e6e194514cc371a9768fa9bb3c2cc1b17609c28db59d8bd16 I; crypto.hash.sha384.bytes I O
    assert_eq 0a274d26d7950aaaefa9957ac93bb0312e1b5f92a79521a94a9530d6c941752753eba328ea7803428ceca6174419c58b "$(hx O)"
    h cc2ebb2d653bca177461156a49fee0bf48827ee89d56a45b24886017b27e281a797cf60450c0108dd8b515317ab46ef87cf799e5916be9ed88ac0e69fc43eea30700ee10b787b8fd50b8d1c31c219ae61483a6323871eaa2d01de2bf9e62031de5c2df3219f9d4154909a37c3578ea54503609aa59f1f397f2ecb9e83f6f634ffc I; crypto.hash.sha384.bytes I O
    assert_eq ae3ca803425526aa880fdd890fc515cad148456c153f873c9c5db8f05f4ea4eb67f44aa9812263d08b4f110d3f0fe9a5 "$(hx O)"
    h 74685ac6dd7803c24b3d8beed21c3a8bbddfdc79d843bf28a7dc1f80f8520507fb8d339deefdd5ce6d784a8d7d2799641c7e78df0c58585c0bb183bb54c9a24d5fdb9c0b9e5d3d55f5b11a6e992f2a4f88de399febb5afc7e0e6c0c63b68b3838935485cb77ceb01bcc79fa0eca9232a98fde65c7582d4217c24b5c45cd0b63204c7a651dbed2bbf43cf489627d5175d0bf70d109c4b714e7c90b7557ae432d456b07aebc401e9ec0fca38313d70a1fb371edf93b8f79e5ae9b642d73917ef784bea13314ea74990e446bb1ce36ca9c1ed66528130a1683f3a3f0ee487d52930ce90930e18bd686d8767d4ffdf21f0 I; crypto.hash.sha384.bytes I O
    assert_eq f5c5d11a7a33bfeb3c432ba1eb697c68f83f77dc8c316dff6ba5c82ee8989eb0d5d196a48b026ac01bd8d1978bd47bde "$(hx O)"
    h 3e53fdefadc9bf5796dc0a18409b5b833497f0da2d988a07a55089a788eeb10a42700c327f43fcd498576156838bdcd99d34a809bb2cd5b79cda357a0f7df1181a8ee33d7f9cfb7ed1af17d7db9cb54b09ca5115aab81173a057e6aa628cedf3c013581b30f4dd863c6d6db838767248139616d41c614a7abbe20d0784a6972c6fc8ca56e9f4f12cb7b376fac9e9e60d6883918bd0766636666cce573f9b556a0bdc29bd3b96dca8ce939c3284a3fdd1fb80f33ff610f2405d9548d1de4614063b454a0e5b3128cec315b1d1ca44c244c80bd80e80f0dce3947e5eb4438506b5185d987adf415ecbefa758137d05bb64 I; crypto.hash.sha384.bytes I O
    assert_eq b83fd49080923ad3bef9c6bcfc4e46ea60614cdba68f8b4d18066ba247ab23c783298a2c7e1da368aa982ef83f38a163 "$(hx O)"
    h 92b991fa216361f58e15dd90b0e8641f35307ab674b67c90e8e5c1cbc00285deb9e6e79832fe23be8e52c2f3c0bd0c2b6074d332160fdfa13dc09f82ee1fbef2920715a2eb2abc80bc9ba4c809744d1a9ad979b1b096384b8c352e726a4a75a42fb7057f2c11e74a0c8cf016037bf0028bdcfdebd3e140c57ee56593e7e876bd343653164434212fe9b4e5727873192a821fcde39b7866d2e1cc3752ff24361b661819e1708a24f026bb6aaf95932071c47621cd3b617cd7dc7521a77d46928ff0f8d1adc5e9b9cdc4f6988ff58feb7190799a6d00819fd4ee17230aa671d06fd13bbffb8dd7bb5dc41d5484c84405f7f1 I; crypto.hash.sha384.bytes I O
    assert_eq a4ca9fea5947fddb57caba71a667aacc7c717b2daaa9937bcd5ace83b245127bd712e04d3ac3e07d8530163e5d8c6c09 "$(hx O)"
}
test_bad_arguments() { assert_rc 2 "crypto.hash.sha384.bytes I"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    h 616263 I
    case $TEST_SHELL in       # init, update and final (measured -j 1: 4.7, 1.95, 6.9 and 8.1 ms)
        bash) _budget=19000 ;;    # bash: 80 rounds, one arithmetic command each, and the state text
        zsh) _budget=8000 ;;      # zsh: one block, one arithmetic command
        bash3) _budget=28000 ;;   # bash 3.2: the same code as bash 5
        dash|ksh) _budget=33000 ;;      # sh: one eval'd text of assignments per block
    esac
    assert_perf "$_budget" 3 "crypto.hash.sha384.bytes I O"
}
