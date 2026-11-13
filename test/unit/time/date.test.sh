# import: time.date

test_formats_the_current_year() {
    xfail_on "bash3 zsh" "uses printf %(fmt)T, which needs bash 4.2+ and does not exist in zsh"
    assert_out "$(date +%Y)" "time.date %Y"
}

test_formats_date_and_time() {
    xfail_on "bash3 zsh" "uses printf %(fmt)T, which needs bash 4.2+ and does not exist in zsh"
    run "time.date '%Y-%m-%d'"
    assert_match "$OUTL" '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
}
