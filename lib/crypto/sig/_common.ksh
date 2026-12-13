# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _common, which ksh93 runs (its arrays through crypto.util's util.ksh).  ksh93's arithmetic is exact
# only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"), and a Montgomery step sums 2N products
# of two B-bit limbs (plus a carry): B = 20 for RSA keeps that below 2^51 up to the 16384-bit moduli
# (820 limbs), and B = 23 for the curves, with 12 limbs for P-256 and 18 for P-384 (2^51.2; the same
# 20 and 30 spare bits above the prime that the lazily reduced values use).
__CRYPTO_SIG_BB=20 __CRYPTO_SIG_EB=23 __CRYPTO_SIG_EN32=12 __CRYPTO_SIG_EN48=18
