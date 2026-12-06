# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.isopen

test_nothing_open() { assert_fails 'net.tls.isopen'; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'net.tls.isopen'; }