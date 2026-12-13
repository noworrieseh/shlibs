# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _dec.  ksh93's arithmetic is a long double, a plain double on arm64: integers are exact only up to
# 2^53, about 9.007 * 10^15, so the fast paths of lib/m (__M_D, the digits one $(( )) holds) stop at 15
# digits here instead of 18.  m._nat has its own ksh variant (_nat.ksh).
__M_D=15
