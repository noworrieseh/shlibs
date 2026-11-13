# Tests the portable defaults of lib/str and lib/time (the files with no extension).
# Plain POSIX sh only, so any POSIX shell can run it:   <shell> test/posix/str.sh
# Run from the repository root (or set STR_TEST_ROOT).  shlibs itself does not load in dash or
# ksh yet, so this sources the files directly.

ROOT=${STR_TEST_ROOT:-.}
. "$ROOT/lib/shlibs/retvar"
for f in declare clear length get push; do . "$ROOT/lib/array/$f"; done
for f in lower upper split urlencode urldecode lstrip rstrip strip stripall trim trimquotes regex words; do
    . "$ROOT/lib/str/$f"
done
. "$ROOT/lib/time/date"

PASS=0 FAIL=0
check() {   # check LABEL EXPECTED ACTUAL
    if [ "$2" = "$3" ]; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
        printf 'FAIL %s: expected [%s] got [%s]\n' "$1" "$2" "$3"
    fi
}
rc() { "$@" >/dev/null 2>&1; echo $?; }
nl='
'

check "lower"                  "hello w0rld" "$(__str_lower 'HeLLo W0rld')"
check "upper"                  "HELLO W0RLD" "$(__str_upper 'HeLLo W0rld')"
check "lower empty"            "" "$(__str_lower '')"

check "split"                  "a${nl}b${nl}${nl}c" "$(__str_split 'a,b,,c' ',')"
check "split long delimiter"   "a${nl}b" "$(__str_split 'a::b' '::')"
check "split literal"          "a${nl}b*c" "$(__str_split 'a.b*c' '.')"
check "split no delimiter"     "abc" "$(__str_split abc ,)"
check "split empty delimiter"  "abc" "$(__str_split abc '')"

check "urlencode"              "a%20b%26c%3Dd%2F~_-." "$(__str_urlencode 'a b&c=d/~_-.')"
check "urlencode utf8"         "%C3%A9" "$(__str_urlencode 'é')"
check "urlencode empty"        "" "$(__str_urlencode '')"
check "urlencode locale kept"  "x" "$(LC_ALL=en_US.UTF-8; __str_urlencode a >/dev/null; [ "$LC_ALL" = en_US.UTF-8 ] && echo x)"
check "urldecode"              "a b&c=d/" "$(__str_urldecode 'a+b%26c%3Dd%2F')"
check "urldecode utf8"         "é" "$(__str_urldecode '%C3%A9')"
check "urldecode keeps stray %" "100% sure %zz" "$(__str_urldecode '100%+sure+%zz')"
check "urldecode %25%41"       "%A" "$(__str_urldecode '%25%41')"

check "lstrip"                 "hello" "$(__str_lstrip '   hello' '[ ]*[ ]')"
check "lstrip literal"         "helloxx" "$(__str_lstrip xxhelloxx xx)"
check "rstrip"                 "hello" "$(__str_rstrip 'helloxxx' 'x*')"
check "strip first only"       "ab-c" "$(__str_strip 'a-b-c' '-')"
check "strip glob longest"     "abc" "$(__str_strip 'abc123def' '[0-9]*')"
check "strip no match"         "abc" "$(__str_strip abc z)"
check "stripall"               "abc" "$(__str_stripall 'a-b-c' '-')"
check "stripall glob"          "abc" "$(__str_stripall 'a1b22c333' '[0-9]')"
check "trim"                   "hi there" "$(__str_trim '   hi there  ')"
check "trim all space"         "" "$(__str_trim '    ')"
check "trimquotes"             "its q" "$(__str_trimquotes "it's \"q\"")"

__str_regex 'abc123def' '([0-9]+)' g;      check "regex group" 123 "$g"
__str_regex 'key=value=x' '=(.*)' g;       check "regex greedy group" "value=x" "$g"
g=STALE; __str_regex 'abc' 'b' g;          check "regex no group is empty" "" "$g"
g=keep; __str_regex 'abc' '([0-9]+)' g;    check "regex no match keeps outvar" keep "$g"
check "regex no match status"  1 "$(rc __str_regex abc '([0-9]+)')"
check "regex bad outvar"       2 "$(rc __str_regex abc '(b)' 'bad name')"
check "regex prints"           "123" "$(__str_regex abc123 '([0-9]+)')"
check "regex leftmost match"   "1" "$(__str_regex 'a1b22' '([0-9]+)')"

__str_words '  a  b	c  ' W
__array_length W n;            check "words count" 3 "$n"
__array_get W 1 v;             check "words second" b "$v"
__str_words '* ?' W
__array_get W 0 v;             check "words keep globs" '*' "$v"
__str_words '' W
__array_length W n;            check "words empty" 0 "$n"
check "words bad name"         2 "$(rc __str_words 'a b' 'bad name')"

check "time.date year"         "$(date +%Y)" "$(__time_date '%Y')"

printf 'RESULT pass=%s fail=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
