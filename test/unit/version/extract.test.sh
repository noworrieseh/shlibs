# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: version

x() { version.extract "$1" R; assert_eq "$2" "$R" "$1"; }

test_version_outputs() {
    x 'GNU bash, version 5.3.15(1)-release (aarch64-apple-darwin24.4.0)' 5.3.15
    x 'zsh 5.9 (arm64-apple-darwin24.0)' 5.9
    x 'git version 2.39.3 (Apple Git-146)' 2.39.3
    x 'jq-1.8.1' 1.8.1
    x 'OpenSSH_9.6p1, LibreSSL 3.3.6' 9.6
    x 'Python 3.12.1' 3.12.1
    x 'curl 8.7.1 (x86_64-apple-darwin23.0) libcurl/8.7.1' 8.7.1
    x 'node v20.11.0' 20.11.0
}

test_prerelease_and_build() {
    x 'tool v1.2.3-rc.1+b5 build' 1.2.3-rc.1+b5
    x 'tool 1.2.3-beta.' 1.2.3-beta
    x 'tool 1.2.3- x' 1.2.3
    x 'tool 1.2.3+b5' 1.2.3+b5
}

test_word_start_only() {
    x 'x86_64 1.2' 1.2
    x 'arm64' ''
    x 'abc1.2 3.4' 3.4
    x 'v2.0' 2.0
    x 'xv2.0 1.1' 1.1
}

test_dotted_preferred() {
    x 'build 1234' 1234
    x 'release 7 version 1.2.3' 1.2.3
}

test_dots() {
    x '1.2.' 1.2
    x '1..2' 1
    x 'a 1. b' 1
}

test_none() {
    R=x
    assert_rc 1 "version.extract 'none here' R"
    version.extract 'none here' R; assert_eq '' "$R"
    run 'version.extract ""'
    assert_empty "$OUT"
    assert_eq 1 "$RC"
}

test_printed() { assert_eq 5.9 "$(version.extract 'zsh 5.9')"; }

test_wrong_arguments() {
    assert_rc 2 'version.extract'
    assert_rc 2 "version.extract a 'bad name'"
}

test_perf() {
    assert_perf 1000 100 "version.extract 'GNU bash, version 5.3.15(1)-release' R"
}
