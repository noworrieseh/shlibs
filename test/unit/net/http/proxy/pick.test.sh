# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.proxy

setup() { unset http_proxy HTTP_PROXY https_proxy HTTPS_PROXY all_proxy ALL_PROXY no_proxy NO_PROXY; }
test_explicit_and_env() {
    net.http.proxy.pick http h 'http://p:3128/' 1 v; assert_eq 0 $?; assert_eq p:3128 "$v"
    net.http.proxy.pick http h p 1 v; assert_eq p:80 "$v" "no scheme: http, port 80"
    http_proxy=http://e:1; https_proxy=http://s:2
    net.http.proxy.pick http h '' 1 v; assert_eq e:1 "$v"
    net.http.proxy.pick https h '' 1 v; assert_eq s:2 "$v"
    net.http.proxy.pick http h '' 0 v; assert_eq '' "$v" "TRUSTENV 0"
}
test_no_proxy() {
    http_proxy=http://e:1; no_proxy='.example.com, other:80'
    net.http.proxy.pick http www.example.com '' 1 v; assert_eq '' "$v"
    net.http.proxy.pick http other '' 1 v; assert_eq '' "$v"
    net.http.proxy.pick http third '' 1 v; assert_eq e:1 "$v"
    net.http.proxy.pick http www.example.com 'http://x:9' 1 v; assert_eq x:9 "$v" "requests: an explicit proxy stays"
    net.http.proxy.pick -a http www.example.com 'http://x:9' 1 v; assert_eq '' "$v" "-a: curl's NO_PROXY"
}
test_unsupported() {
    assert_rc 1 'net.http.proxy.pick http h https://p:1 1 v'
    assert_rc 1 'net.http.proxy.pick http h http://u:p@p:1 1 v'
    assert_rc 2 'net.http.proxy.pick http h p 1'
}

test_perf() {
    no_proxy='a,b,c'
    case $TEST_SHELL in dash|bash3) _budget=3000 ;; *) _budget=800 ;; esac
    assert_perf "$_budget" 50 'net.http.proxy.pick http h http://p:1 1 v'
}
