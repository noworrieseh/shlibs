# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

test_strict_semver() {
    for v in 0.0.0 1.2.3 10.20.30 1.0.0-alpha 1.0.0-0.3.7 1.0.0-x.7.z.92 1.0.0-alpha+001 \
             1.0.0+20130313144700 1.0.0-beta+exp.sha.5114f85 1.2.3-0a 1.0.0--1; do
        assert_ok "version.issemver '$v'"
    done
}

test_not_strict() {
    for v in 1 1.2 1.2.3.4 v1.2.3 01.2.3 1.02.3 1.2.03 1.2.3-01 1.2.3-rc.01 x.y.z ''; do
        assert_rc 1 "version.issemver '$v'"
    done
}

test_wrong_arguments() { assert_rc 2 'version.issemver'; }

test_perf() { assert_perf 500 200 'version.issemver 1.2.3-rc.1+b5'; }
