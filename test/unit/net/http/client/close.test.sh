# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.close

test_nothing_open() { assert_rc 0 'net.http.client.close'; assert_rc 0 'net.http.client.close'; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 200 'net.http.client.close'; }