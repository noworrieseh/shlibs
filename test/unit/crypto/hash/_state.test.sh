# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash._state
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# crypto.hash._state (internal): the parser of the text state that crypto.hash.md5, .sha1 and .sha256
# pass from init to update to final.  __crypto_hash_state_text in every shell; the loader is
# __crypto_hash_state_load in bash and _zload in zsh.  Under sh crypto.hash._stream splits the words
# itself, and the hashes' own tests cover its count checks.

# ld TEXT WORDS BLOCK: the status of this shell's loader on TEXT; the loaded parts in LD_H, LD_T, LD_M.
ld() {
    local st=$1 _s_total
    local -a _H _m _s_v
    case $TEST_SHELL in
        bash|bash3) __crypto_hash_state_load st "$2" "$3" || return
                    LD_H="${_H[*]}" LD_T=$_s_total LD_M="${_m[*]}" ;;
        zsh) __crypto_hash_state_zload st "$2" "$3" || return
             LD_H="${(j: :)_s_v[1,$2]}" LD_T=${_s_v[$2 + 1]} LD_M="${(j: :)_s_v[$2 + 2,-1]}" ;;
        *) return 3 ;;
    esac
}
# words N FROM: N decimal words FROM, FROM+1, ...
words() { _w= _i=0; while [ "$_i" -lt "$1" ]; do _w="$_w $(($2 + _i))"; _i=$((_i + 1)); done; echo "${_w# }"; }

test_text() {
    for t in '1 2 3 4 0' '0 0 0 0 0' '4294967295 1 2 3 63 1 2' '10 20 30 40 100'; do
        assert_rc 0 "__crypto_hash_state_text '$t'" "[$t]"
    done
    for t in '' ' ' ' 1 2 3 4 0' '1 2 3 4 0 ' '1 2  3 4 0' '1 2 3 4 a' '1 2 3 4 -1' '1 2 3 4 0;' \
             '01 2 3 4 0' '1 2 3 4 00' '1 2 3 4 1 07' '1	2 3 4 0' '1 2 3 4 0x0' '1 2 3 4 +1'; do
        assert_rc 2 "__crypto_hash_state_text '$t'" "[$t]"
    done
}
test_load_parts() {
    case $TEST_SHELL in dash|ksh) skip_on "dash ksh" "dash and ksh split the words in crypto.hash._stream"; return 0 ;; esac
    ld '1 2 3 4 0' 4 64; assert_eq 0 $? "no carry"
    assert_eq '1 2 3 4' "$LD_H" "words"; assert_eq 0 "$LD_T" "total"; assert_eq '' "$LD_M" "carry"
    ld '9 8 7 6 5 4 3 2 66 1 2' 8 64; assert_eq 0 $? "a carry"
    assert_eq '9 8 7 6 5 4 3 2' "$LD_H"; assert_eq 66 "$LD_T"; assert_eq '1 2' "$LD_M"
}
test_load_bounds() {
    case $TEST_SHELL in dash|ksh) skip_on "dash ksh" "dash and ksh split the words in crypto.hash._stream"; return 0 ;; esac
    assert_rc 2 "ld '1 2 3 4' 4 64" "WORDS words, no total"
    assert_rc 0 "ld '1 2 3 4 128' 4 64" "TOTAL mod BLOCK = 0"
    assert_rc 0 "ld '1 2 3 4 63 $(words 63 1)' 4 64" "63 carry bytes: WORDS + BLOCK words"
    assert_rc 2 "ld '1 2 3 4 64 $(words 64 1)' 4 64" "WORDS + BLOCK + 1 words"
    assert_rc 2 "ld '1 2 3 4 3 1 2' 4 64" "one carry byte short"
    assert_rc 2 "ld '1 2 3 4 3 1 2 3 4' 4 64" "one carry byte over"
    assert_rc 2 "ld '1 2 3 4 0' 5 64" "an MD5-sized state is not a SHA-1 state"
    assert_rc 0 "ld '$(words 8 1) 127 $(words 127 0)' 8 128" "a 128-byte block, 127 carried"
    assert_rc 2 "ld '$(words 8 1) 127 $(words 63 0)' 8 128" "a 128-byte block, a carry for 64"
    assert_rc 2 "ld '01 2 3 4 0' 4 64" "a leading zero in a word"
    assert_rc 2 "ld '1 2 3 4 01' 4 64" "a leading zero in the total"
    assert_rc 2 "ld '1 2 3 4 1 05' 4 64" "a leading zero in the carry"
    assert_rc 2 "ld '' 4 64" "empty"
    assert_rc 2 'ld "1 2 3 4 0 \$(touch pwned)" 4 64' "text that is not numbers"
    assert_fails '[ -e pwned ]' "nothing was run"
}
test_no_leaks() {
    case $TEST_SHELL in dash|ksh) __crypto_hash_state_text '1 2 3 4 0' ;; *) ld '1 2 3 4 1 7' 4 64 ;; esac
    assert_no_vars _s_
    assert_no_vars __crypto_hash_state
}

# ---- performance ------------------------------------------------------------

test_perf() {
    st='1779033703 3144134277 1013904242 2773480762 1359893119 2600822924 528734635 1541459225 70 1 2 3 4 5 6'
    assert_perf 60 200 "__crypto_hash_state_text '$st'" "the text check of a SHA-256 state"   # 10 to 15 us
    case $TEST_SHELL in dash|ksh) return 0 ;; esac
    assert_perf 250 200 "ld '$st' 8 64" "a SHA-256 state, loaded (through the test's ld)"   # 40 to 60 us
}
