# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.names
# import: data.array.join
# import: data.array.length
# import: data.array

test_exported_only() {
    data.array.global N
    export SHLIBS_TEST_EXPORTED=1
    SHLIBS_TEST_PLAIN=1
    env.names N
    data.array.join N ' ' all
    case " $all " in *' SHLIBS_TEST_EXPORTED '*) ;; *) fail "exported name missing" ;; esac
    case " $all " in *' SHLIBS_TEST_PLAIN '*) fail "unexported name listed" ;; esac
    case " $all " in *' PATH '*) ;; *) fail "PATH missing" ;; esac
}

test_bad_name() {
    assert_rc 2 "env.names 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global N
    case $TEST_SHELL in zsh) _b=500 ;; *) _b=10000 ;; esac
    assert_perf "$_b" 20 'env.names N'
}
