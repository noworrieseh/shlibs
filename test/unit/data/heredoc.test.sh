# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.heredoc

NL='
'

test_reads_the_lines_into_outvar() {
    v=
    data.heredoc v <<'EOF'
two lines
of text
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq "two lines${NL}of text" "$v" "the last line's newline is not kept"
}

test_keeps_the_text_as_written() {
    v=
    data.heredoc v <<'EOF'
    leading blanks

tab	here
back\slash \n "double" 'single'
$(touch pwned) `touch pwned` $HOME ${x-y}
trailing blanks  
EOF
    assert_eq "    leading blanks${NL}${NL}tab	here${NL}back\\slash \\n \"double\" 'single'${NL}\$(touch pwned) \`touch pwned\` \$HOME \${x-y}${NL}trailing blanks  " "$v"
    if [ -e pwned ]; then fail "the text was executed"; fi
}

test_blank_lines_at_the_end_are_kept() {
    v=
    data.heredoc v <<'EOF'
a


EOF
    assert_eq "a${NL}${NL}" "$v" "two blank lines: the text ends in two newlines, the last line's own not kept"
}

test_prints_without_outvar() {
    E_OUT=$(data.heredoc <<'EOF'
one
  two
EOF
)
    assert_eq "one${NL}  two" "$E_OUT"
}

test_a_last_line_without_a_newline() {
    printf 'a\nb' > lastline.txt
    v=
    data.heredoc v < lastline.txt; rc=$?
    assert_eq 0 "$rc"
    assert_eq "a${NL}b" "$v"
}

test_empty_is_status_1_and_empties_outvar() {
    v=old
    data.heredoc v <<'EOF'
EOF
    rc=$?
    assert_eq 1 "$rc"
    assert_eq '' "$v"
    v=old
    data.heredoc v </dev/null; rc=$?
    assert_eq 1 "$rc" "standard input at its end"
    assert_eq '' "$v"
    v=old
    data.heredoc --code v </dev/null; rc=$?
    assert_eq 1 "$rc" "--code: empty is still 1"
    v=old
    data.heredoc v <<'EOF'

EOF
    rc=$?
    assert_eq 1 "$rc" "one blank line is an empty text"
}

test_local_is_text_without_code() {
    v=
    data.heredoc v <<'EOF'
    local x=1
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq '    local x=1' "$v"
}

test_code_accepts_code() {
    v=
    data.heredoc --code v <<'EOF'
    if [ "$1" = x ]; then
        n=$((n + 1))
    fi
    locally=1; echo local >/dev/null
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq "    if [ \"\$1\" = x ]; then${NL}        n=\$((n + 1))${NL}    fi${NL}    locally=1; echo local >/dev/null" "$v"
}

test_code_refuses_a_local_line() {
    v=old
    data.heredoc --code v <<'EOF'
    x=1
    local y=2
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq old "$v" "OUTVAR left alone"
    data.heredoc --code v <<'EOF'
local
EOF
    rc=$?
    assert_eq 2 "$rc" "a bare local at the margin"
    data.heredoc --code v <<'EOF'
	local	y
EOF
    rc=$?
    assert_eq 2 "$rc" "after a tab, and a tab after it"
}

test_code_refuses_what_does_not_parse_and_runs_nothing() {
    v=old
    data.heredoc --code v <<'EOF'
    touch pwned
    if then fi (
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq old "$v"
    if type __data_heredoc_chk >/dev/null 2>&1; then fail "the check's function was left behind"; fi
    data.heredoc --code v <<'EOF'
    touch pwned
EOF
    rc=$?
    assert_eq 0 "$rc" "code that parses"
    if [ -e pwned ]; then fail "the parse check ran the code"; fi
}

test_bad_arguments() {
    assert_rc 2 'data.heredoc a b </dev/null' "two OUTVARs"
    assert_rc 2 "data.heredoc 'bad name' </dev/null"
    assert_rc 2 'data.heredoc v --code </dev/null' "--code only comes first"
    assert_rc 2 'data.heredoc --code --code </dev/null'
}

test_leaves_nothing_behind() {
    data.heredoc v <<'EOF'
x
EOF
    data.heredoc --code v <<'EOF'
    local x
EOF
    assert_no_vars __dh_
}

# ---- performance ------------------------------------------------------------

perf_text() {
    data.heredoc v <<'EOF'
    if [ "$1" = apple ]; then
        n=$((n + 1))
    fi
EOF
}
perf_code() {
    data.heredoc --code v <<'EOF'
    if [ "$1" = apple ]; then
        n=$((n + 1))
    fi
EOF
}

# A three-line here-document costs 79 us in bash 5.3, 209 in bash 3.2, 213 in zsh, 47 in dash and 179 in
# ksh93 (measured); with --code 778, 835, 843, 517 and 238, the parse check's subshell (ksh93 does not
# fork for it).  The budgets are about 4 times the slowest.
test_perf() {
    assert_perf 1000 100 'perf_text' 'a three-line here-document'
}

test_perf_code() {
    assert_perf 3500 50 'perf_code' 'the same, --code (one subshell)'
}
