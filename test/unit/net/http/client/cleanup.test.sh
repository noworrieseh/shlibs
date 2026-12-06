# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.cleanup

test_removes_the_file() { : >f; HTTP_BODY=$PWD/f; net.http.client.cleanup; assert_no_file f; assert_eq "" "$HTTP_BODY"; }
test_nothing_to_remove() { HTTP_BODY=; assert_ok "net.http.client.cleanup"; }

# ---- performance ------------------------------------------------------------

test_perf() { HTTP_BODY=; assert_perf 50 500 "net.http.client.cleanup"; }