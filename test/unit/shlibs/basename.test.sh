# import: shlibs.basename

test_matches_system_basename() {
    for p in /a/b/c.txt /a/b/ a /; do
        run "basename $p"; _e=$OUTL
        assert_out "$_e" "shlibs.basename $p" "basename $p"
    done
}
