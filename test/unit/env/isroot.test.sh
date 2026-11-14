# import: env.isroot

test_isroot() {
    if [ "$(id -u)" = 0 ]; then assert_ok "env.isroot"; else assert_fails "env.isroot"; fi
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.isroot'
}
