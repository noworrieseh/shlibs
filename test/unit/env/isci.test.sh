# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isci

clear_ci() { unset CI JENKINS_URL TEAMCITY_VERSION TF_BUILD CODEBUILD_BUILD_ID BUILD_ID BUILD_NUMBER; }

test_ci() {
    clear_ci
    assert_fails "env.isci"
    CI=true;  assert_ok "env.isci"
    CI=false; assert_fails "env.isci"
    CI=0;     assert_fails "env.isci"
    clear_ci; JENKINS_URL=http://j; assert_ok "env.isci"
    clear_ci; BUILD_ID=1; assert_fails "env.isci"
    BUILD_NUMBER=2; assert_ok "env.isci"
    clear_ci
}

# ---- performance ------------------------------------------------------------

test_perf() {
    clear_ci
    assert_perf 50 1000 'env.isci'
}
