# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base dash
shlibs.import m.fix._fix

# See _stream.dash, which ksh93 runs: its arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93:
# 53-bit arithmetic").  The 32-bit hashes need nothing more.  SHA-384 and SHA-512 (sha384/_blocks.ksh)
# keep their 64-bit words as two 32-bit halves, _H0h _H0l .. for the state, the registers and the
# schedule, so the state text's halves go to and come from those names (__crypto_hash_stream_swords
# for BLOCK 128), which update and final make local here; the block also leaves each state word as one
# signed 64-bit text in _H0.. for the digest.  The sh file's own locals are made local here as well:
# its local line with a newline in IFS's value is not one ksh93's emulated local can read.
__m_fix_base __crypto_hash_stream_swords
__m_fix_base __crypto_hash_stream_update
__m_fix_base __crypto_hash_stream_final

__crypto_hash_stream_swords() {
    [ "$2" -eq 128 ] || { __crypto_hash_stream_swords_base "$@"; return; }
    local i=0 a= o=
    while [ $i -lt $(($1 / 2)) ]; do
        a="$a _H${i}h=\${$((2 * i + 1))} _H${i}l=\${$((2 * i + 2))}"
        o="$o \"\$_H${i}h\" \"\$_H${i}l\""
        i=$((i + 1))
    done
    a="$a _s_total=\${$(($1 + 1))}"
    eval "__CRYPTO_HASH_STREAM_SIN$1_$2=\$a __CRYPTO_HASH_STREAM_SOUT$1_$2=\${o# }"
}

__crypto_hash_stream_update() {
    local _H0h _H0l _H1h _H1l _H2h _H2l _H3h _H3l _H4h _H4l _H5h _H5l _H6h _H6l _H7h _H7l _ah _al _bh _bl \
          _ch _cl _dh _dl _eh _el _fh _fl _gh _gl _hh _hl _w0h _w0l _w1h _w1l _w2h _w2l _w3h _w3l _w4h \
          _w4l _w5h _w5l _w6h _w6l _w7h _w7l _w8h _w8l _w9h _w9l _w10h _w10l _w11h _w11l _w12h _w12l _w13h \
          _w13l _w14h _w14l _w15h _w15l _th _tl _ul
    local IFS _s_st _s_arr _s_t _s_in _s_total _s_k _s_w _s_bl _s_bv _s_b _s_i _s_a _s_o
    __crypto_hash_stream_update_base "$@"
}

__crypto_hash_stream_final() {
    local _H0h _H0l _H1h _H1l _H2h _H2l _H3h _H3l _H4h _H4l _H5h _H5l _H6h _H6l _H7h _H7l _ah _al _bh _bl \
          _ch _cl _dh _dl _eh _el _fh _fl _gh _gl _hh _hl _w0h _w0l _w1h _w1l _w2h _w2l _w3h _w3l _w4h \
          _w4l _w5h _w5l _w6h _w6l _w7h _w7l _w8h _w8l _w9h _w9l _w10h _w10l _w11h _w11l _w12h _w12l _w13h \
          _w13l _w14h _w14l _w15h _w15l _th _tl _ul
    local IFS _s_st _s_out _s_pad _s_d _s_t _s_in _s_total _s_w _s_bl _s_bv _s_b _s_i _s_a _s_o _s_n _s_z \
          _s_zeros _s_bits _s_v _s_wb
    __crypto_hash_stream_final_base "$@"
}
