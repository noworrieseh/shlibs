# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# POSIX sh (/bin/dash): arithmetic produces -2^63 as a number and reads that number back from a
# variable correctly (a pasted literal is clamped, so the portable form below cannot be used here).
# Every other user of __m_fix_minword is the default file's function.
__m_fix_minword() {
    eval "$1=\$(( -9223372036854775807 - 1 ))"
}
