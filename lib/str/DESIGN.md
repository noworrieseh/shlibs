<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/str: string functions

Functions that produce a string take an optional last argument, OUTVAR: the result is stored there,
or printed with a newline when OUTVAR is left out (see "Return values" in AGENTS.md). Use OUTVAR on hot
paths: `$(...)` costs a subshell (about 750 us in bash) and drops trailing newlines, while OUTVAR costs a
few microseconds and keeps the value exactly. Tests (`str.eq`, `str.isint`, ...) only set their status.
The file with no extension works in every POSIX shell; `.bash` and `.zsh` exist only where the
shell can do it faster or needs other syntax. When two variants exist they must behave identically.

Conventions for every function:

- **Status:** 0 success or true; 1 false, not found or no match (an OUTVAR is then set to the empty
  string, unless the table says otherwise); 2 usage error: wrong number of arguments, a bad OUTVAR or
  array name (checked with `shlibs.isvarname`), or a number that is not an integer.
- **Literal or pattern:** a SUB, PREFIX, SUFFIX or DELIM is literal text. A PAT is a glob pattern (bash
  `case` syntax: `*`, `?`, `[...]`); pass it through `str.escape` to match text literally. A REGEX is a
  POSIX extended regular expression.
- **Characters:** text is ASCII or UTF-8, in every shell. Lengths, positions, widths, `?` and `[...]`
  in a PAT, and white space count characters, not bytes: bash and zsh in a UTF-8 locale, and dash
  always (its own `.sh` files, below, "UTF-8 in dash"). `str.ord`, `str.chr`, `str.urlencode` and
  `str.urldecode` work on bytes by design. The
  character-class tests and `str.quote` are ASCII only, with the letters spelled out, because ranges such
  as `[a-z]` can match other characters outside the C locale.
- **Numbers** are read with `str.isint`, so `08` is eight (not a bad octal number) and `+3` is three.
- **Arrays** made by `str.split`, `str.lines`, `str.words` and `str.rematch` are `data.array.*` arrays (see
  lib/data/array/DESIGN.md), replaced each time. The bash and zsh variants put results into them with
  `data.array.*` too; `words.zsh` splits into a work array and copies it with `data.array.fill`, and
  `rematch.zsh` pushes `$MATCH` and `$match` straight into the caller's array.

## Functions

### Tests (status only)

| function | meaning | files |
|---|---|---|
| `str.eq S1 S2` | equal; literal, glob characters are not patterns | default |
| `str.ieq S1 S2` | equal ignoring case | default: equal or different-length strings are settled at once, otherwise both go through `str.lower` (shell code for ASCII in `sh` and bash 3; a process each only for other text) |
| `str.lt S1 S2`, `str.gt S1 S2` | S1 sorts before (after) S2 in byte order, the order `data.array.sort` uses (`B` before `a`, `10` before `9`) | default runs `expr` (one process: test(1) has no ordering in POSIX); `.bash` (`.zsh` sources it) uses `[[ < ]]` with `local LC_ALL=C`; `.ksh` sources the `.bash` file (`shlibs.base bash`); `gt` calls `lt` |
| `str.startswith S PREFIX`, `str.endswith S SUFFIX`, `str.contains S SUB` | literal; an empty PREFIX, SUFFIX or SUB is always found | default |
| `str.istartswith S PREFIX`, `str.iendswith S SUFFIX` | the same, ignoring case; on `str.sub` + `str.ieq` (ASCII text needs no process) | default |
| `str.match S PAT` | the whole of S matches the glob PAT | default; `.zsh` (`${~2}`) |
| `str.isempty S` | S is empty; status 2 for no argument, so an unquoted empty variable is caught | default |
| `str.isint S [OUTVAR]` | an optional `+` or `-` and digits; OUTVAR gets the value without sign or leading zeros (`-007` gives `-7`) | default |
| `str.isdigit S...` | every S is not empty and only digits (`0-9`); several S cost one call; status 2 for no argument | default |
| `str.isalpha`, `str.isalnum`, `str.isspace S` | not empty, and only letters / letters and digits / white space (`[:space:]`) | default |
| `str.ishex S` | not empty, and only `0-9a-fA-F`; no `0x` prefix and no even-length rule (`validate.hex` adds both) | default |
| `str.isupper S`, `str.islower S` | Python's rule: at least one letter of that case and none of the other (`ABC-1` is upper, `123` is neither) | default |

All tests return 2 unless given exactly the arguments shown (`str.isdigit` takes one or more).

### Inspecting

| function | meaning | files |
|---|---|---|
| `str.len S [OUTVAR]` | length in characters of the current locale | default: `${#1}`. `.sh`: dash counts bytes in every locale, so in a UTF-8 locale (`LC_ALL`, else `LC_CTYPE`, else `LANG`) a string with a byte above 127 is its bytes less its continuation bytes (0x80-0xBF), cut out one at a time (linear); ASCII, and any other locale, is `${#1}` |
| `str.index S SUB [OUTVAR]`, `str.rindex S SUB [OUTVAR]` | 0-based position of the first (last) SUB; status 1 if absent. An empty SUB is at 0 (at the end) | default |
| `str.count S SUB [OUTVAR]` | non-overlapping occurrences from the left (`aaaa` holds `aa` twice); an empty SUB gives length + 1, as in Python | default cuts at each SUB; `.bash` (`.zsh` sources it) removes every SUB with `${1//"$2"}` and divides the length removed by `${#2}` (about 20 us either way for a short string; the expansion wins as SUB gets frequent) |
| `str.sub S START LEN [OUTVAR]` | LEN characters from START. Negative START counts from the end; LEN empty means to the end, negative LEN stops that many before the end (bash's `${s:START:LEN}`). Out-of-range positions are clamped, never an error | default cuts with a pattern of N `?` built by doubling; `.bash` (`.zsh` sources it) replaces only `__str_sub_take` with `${1:$2:$3}` |
| `str.field S DELIM N [OUTVAR]` | field N (1-based, as in cut and awk); status 1 when S has fewer fields; empty DELIM is status 2 | default |
| `str.ord S [OUTVAR]` | value 0-255 of the first byte of S, in the C locale (`é` gives 195) | one file: `shlibs.printf '%d' "'c"` |

### Case

| function | meaning | files |
|---|---|---|
| `str.lower S [OUTVAR]`, `str.upper S [OUTVAR]` | | default: ASCII text converted in shell code by `str._case` (no process, about 120 us on bash 3.2), other text through `tr` (a process; a `.` after S keeps trailing newlines); `.bash` (`${1,,}`), `.zsh` (`${(L)1}`), `.ksh` (`typeset -l`, `-u`; UTF-8 too). bash 3 uses the default: case conversion needs bash 4 |
| `str.capitalize S [OUTVAR]` | first character upper case, the rest unchanged (bash's `${s^}`; Python also lowers the rest) | default: `str.upper` on one character (no process for ASCII); `.bash` (`${1^}`), `.zsh` |

### Removing and replacing

| function | meaning | files |
|---|---|---|
| `str.trim`, `str.ltrim`, `str.rtrim S [OUTVAR]` | remove white space (`[:space:]`) from both ends, the start, the end | default |
| `str.lstrip S PAT [OUTVAR]`, `str.rstrip S PAT [OUTVAR]` | remove the longest match of PAT at the start (`${1##$2}`) or end (`${1%%$2}`) | default; `.zsh` (`${~2}`) |
| `str.strip S PAT [OUTVAR]` | remove the first match of PAT (leftmost, longest there) | default only: `str.replace` with an empty replacement (see Decisions) |
| `str.stripall S PAT [OUTVAR]` | remove every match (leftmost-longest, non-overlapping) | default: `str.replaceall` with an empty replacement; `.bash` (`${1//$2}`), `.zsh` |
| `str.stripzeros S [OUTVAR]` | remove leading `0`s only: `007` becomes `7`, `000` and the empty string become empty. Numeric parsers repeat this cut inline; `str.isint` also handles a sign and supplies `0` for an all-zero result | default |
| `str.trimquotes S [OUTVAR]` | remove every `'` and `"` | default; `.bash` (`.zsh` sources it) |
| `str.replace VAR PAT REP` | the first match of PAT in `$VAR` becomes the literal REP, stored back in VAR; status 1 no match (an empty PAT never matches), 2 bad VAR or argument count | default `${s%%PAT*}` and `${s##PAT}`; `.zsh` (`${~2}`) |
| `str.replaceall VAR PAT REP` | every match, left to right, longest at each position, non-overlapping; REP is not searched again; an empty match (PAT `*`) moves on one character | as `replace` |
| `str.replaceallsub VAR SUB REP` | `str.replaceall` for literal text: every SUB, left to right, non-overlapping, becomes REP; glob characters, a leading `#` or `%`, `&` and `\` are all literal; status 1 when SUB does not occur (an empty SUB never does), 2 bad VAR or argument count | default `${s%%"SUB"*}` and `${s#*"SUB"}`; `.bash` (`.zsh` sources it) redefines only `__str_replaceallsub_do`, with one `${s//"SUB"/"REP"}` (see Decisions) |
| `str.replaceallsub_fast VAR SUB REP` | `str.replaceallsub` without the argument-count and name checks, for VARs the caller's own code names (lib/docopt/parse) | the alias points at `__str_replaceallsub_do`, so each shell runs its own variant; about 10 us a call in bash and zsh, 15 us in dash, against about 25 and 19 us checked |

### Building

| function | meaning | files |
|---|---|---|
| `str.chr N [OUTVAR]` | the byte with value N, 1 to 255 (0 cannot be held in a variable) | one file: an octal escape through `shlibs.printf` |
| `str.repeat S COUNT [OUTVAR]` | S repeated COUNT (0 or more) times, built by doubling | default |
| `str.append NAME S` | S added to the end of the variable NAME (unset counts as empty), in place like `str.replace`; prints nothing; status 2 for a bad NAME or not exactly two arguments, NAME unchanged. S is never evaluated, split or matched. It has no locals, so NAME may be any variable, even a reserved `__str_*` one or a local of the caller | default: `eval "NAME=${NAME-}$2"` after `shlibs.isvarname`; `.bash` (`.zsh` sources it) `eval "NAME+=$2"`, which does not copy the current value first: 20000 appends of 10 bytes took 3.2 s in the default, 0.2 s with `+=` (bash and zsh). A `declare -i` variable is not supported |
| `str.lpad`, `str.rpad`, `str.center S WIDTH CHAR [OUTVAR]` | pad with CHAR (one character; empty means a space) to WIDTH characters; `center` puts an odd remainder on the right; a longer S is unchanged | default, uses `str.repeat` |
| `str.truncate S WIDTH SUFFIX [OUTVAR]` | S cut to WIDTH characters, SUFFIX (`...` or empty) taking the last ones; status 2 if SUFFIX is longer than WIDTH and S must be cut | default, uses `str.sub` |
| `str.reverse S [OUTVAR]` | characters in reverse order | default (a loop); `.zsh` (`${(j::)${(@Oa)${(@s::)1}}}`) |
| `str.dedent S [OUTVAR]` | remove the leading blanks (spaces, tabs) common to every non-blank line, like Python's `textwrap.dedent`; blank lines come out empty; a tab and a space are different | default |
| `str.indent S PREFIX [OUTVAR]` | add PREFIX to every non-blank line (`textwrap.indent`) | default |
| `str.wrap S WIDTH [OUTVAR]` | fill the words of S into lines of at most WIDTH characters (`textwrap.fill`); white space is collapsed, a longer word gets its own line | default |

`dedent` and `indent` keep a trailing newline (visible in OUTVAR).

### Splitting

| function | meaning | files |
|---|---|---|
| `str.split S DELIM [ARRAYVAR]` | the parts into ARRAYVAR, or printed one per line. Empty parts are kept (`a,,b`; a trailing DELIM gives a trailing empty part); an empty DELIM gives the whole string; searched left to right, no overlaps (`a:::b` at `::` is `a`, `:b`) | `split.zsh`: zsh's own `"${(@ps:DELIM:)S}"`. Default: see "str.split" below |
| `str.lines S ARRAYVAR` | the lines of S; a final newline does not start another line; the empty string has none | default, uses `str.split` |
| `str.words S ARRAYVAR` | split on white space (space, tab, newline), empty fields dropped | default `set -- $1` with `set -f`; `.bash` `read -a`; `.zsh` `${=1}` into a work array, then `data.array.fill` |
| `str.partition S DELIM HEADVAR TAILVAR`, `str.rpartition ...` | split at the first (last) DELIM; status 1 when absent, with HEAD = S (`rpartition`: TAIL = S) and the other empty, as Python does | default |

### Regular expressions

| function | meaning | files |
|---|---|---|
| `str.regex S REGEX [OUTVAR]` | capture group 1 (empty if none) in OUTVAR or printed; status 0 match, 1 no match (OUTVAR emptied), 2 bad OUTVAR or REGEX | default `sed -E` (two processes); `.bash` (`[[ =~ ]]`, `BASH_REMATCH`), `.zsh` (`$match`), `.ksh` (`.sh.match`; `regex.match` tells a bad REGEX from no match) |
| `str.rematch S REGEX ARRAYVAR` | the match (element 0) and every group (1, 2, ...; empty when it took no part) into ARRAYVAR | default `sed -E`, at most nine groups; `.bash` (`BASH_REMATCH`), `.zsh` (`$MATCH`, `$match`), `.ksh` (`.sh.match`, which drops trailing groups that took no part: the groups are counted in REGEX, lib/regex/DESIGN.md) |
| `str.resub S REGEX REP [OUTVAR]` | every match replaced by REP in sed syntax (`&`, `\1` to `\9`, `\&`, `\\`); status 0 whether or not it matched, 2 for a bad REGEX or REP | one file: `sed -E` in every shell (see Decisions) |

The `sed` versions treat S line by line (`^` and `$` match at each line), and S must not hold the bytes
`\001`, `\036` or `\037`, which mark the match.

### Encoding and quoting

| function | meaning | files |
|---|---|---|
| `str.base64enc S [OUTVAR]`, `str.base64dec TEXT [OUTVAR]` | Base64 of the bytes of S (RFC 4648, `=` padding, no line breaks), and back; `base64dec` returns 1 for bad Base64 or a result with a NUL byte | one file each, on `data.bytes.fromstr` + `data.bytes.b64enc` and `data.bytes.b64dec` + `data.bytes.tostr` (lib/data/bytes); `fromstr` runs `od` in `sh` |
| `str.escape S [OUTVAR]` | backslash in front of every character that is special in a glob in any shell: `\ * ? [ ] ( ) \| < > ^ # ~ !`. The result matches S literally as a PAT | default; `.sh` for sh (dash), which leaves `^` unescaped |
| `str.quote S [OUTVAR]` | S quoted so `eval` reads it back as one word, like Python's `shlex.quote`: safe strings (`A-Za-z0-9@%+=:,./_-`) as they are, `''` for empty, otherwise single quotes with `'` as `'\''`. The same in every shell, unlike `printf %q` | default |
| `str.squote S [OUTVAR]` | S always in single quotes, with `'` as `'\''` (GNU stat's `%N` style); was a private helper in `cmd.gnustat` | default (a loop: rescans the rest at every `'`); `.bash` (`${1//\'/$r}`, bash 3.2 on; `.zsh` sources it): 2 ms instead of 270 ms for a 34 KB text, which `shlibs.export` quotes by the hundred |
| `str.urlencode S [OUTVAR]` | every byte except `A-Za-z0-9.~_-` as `%XX`, byte by byte in the C locale (UTF-8 is encoded as its bytes) | one file: unreserved runs copied in one step, ASCII punctuation from a table, other bytes through `shlibs.printf '%02X' "'c"` |
| `str.urldecode S [OUTVAR]` | `+` becomes a space, `%XX` is decoded; a `%` not followed by two hex digits, and `%00`, are left as they are | the result is built as a printf format (literal `%` and `\` doubled, escapes as `\ooo`) and formatted once with `shlibs.printf`; one file |

## Decisions and limits

- **UTF-8 in dash.** dash has no multibyte support: `${#s}`, `${s#?}`, and `?` and `[...]` in a
  pattern all work on bytes, and its `[[:space:]]` knows only ASCII. The functions that count, cut or
  match characters therefore have `.sh` files for dash, built on the internal helpers in `_utf8`:
  - counting: `len`, `sub`, `index`, `rindex`, `truncate`, `lpad`, `rpad`, `center` (CHAR may be any
    one character), `wrap`, `reverse`, `capitalize`, `istartswith`, `iendswith`. A character is a
    lead byte and its continuation bytes (0x80-0xBF): the length is the bytes less the continuation
    bytes, and `__str_u8_take` takes N characters by taking N bytes, completing the character the
    last one started and counting what it got (never more than N), a few rounds even for text that is
    mostly multibyte.
  - white space: `trim`, `ltrim`, `rtrim`, `isspace` and the word breaks of `wrap` also count the
    Unicode spaces bash and zsh count in a UTF-8 locale on macOS (U+00A0, U+1680, U+2000-U+200A,
    U+2028, U+2029, U+202F, U+205F, U+3000; not U+0085 or U+200B). glibc's `[:space:]` leaves out the
    no-break ones, so bash on Linux can differ there.
  - patterns: `match`, `lstrip`, `rstrip`, `replace` and `replaceall` (and `strip`, `stripall`
    through them). When a PAT has `?` or `[` and the text is not ASCII, the match runs on a copy with
    one byte per character: the characters PAT names get bytes of their own (0x80-0xFE), every other
    non-ASCII character becomes 0xFF, which PAT cannot tell apart from each other anyway. Only lengths
    are taken from the copy; the result is cut from the original with `__str_u8_take`, so the text
    may hold any number of different characters and REP goes in as it is. Two limits: a `[...]` range
    or class meant to match non-ASCII characters (`[à-ü]`, `[[:alpha:]]` for `é`) still matches bytes,
    and so does a PAT that names more than 127 different non-ASCII characters.
  ASCII text takes the same path as before at the cost of one `case`, and nothing here depends on
  the locale: dash text is UTF-8.
- **Case conversion runs tr in a UTF-8 locale.** ASCII letters are converted in shell code (`_case`);
  other text goes to `tr`, which sees only exported variables, and scripts often set `LC_ALL` without
  exporting it. `tr` therefore gets `LC_ALL` explicitly: the caller's locale when `LC_ALL`, `LC_CTYPE`
  or `LANG` names UTF-8, else `C.UTF-8` (`__str_case_locale`). This is the default file, so bash 3.2
  (which uses it) and dash both convert `é` whether or not the locale is exported.

- **No global state.** Every function keeps its working values in `local`s prefixed with its own
  name (`__str_center_w`, `__sst_q` in `__str_sub_take`), and helpers hand results back through a
  variable their caller names (`__str_sub_take STRING START LEN OUTVAR`, `__str_urldecode_lit TEXT
  FMTVAR`, `__str_urlencode_hex CHAR OUTVAR`). Other modules use the public names: `str.isint S VAR`
  and `str.repeat S N VAR` replace the old `__str_isint_n`/`__str_isint_d` and `__str_repeat_b`/
  `__str_repeat_out` pairs, which passed results through globals. A caller may name any variable but
  the reserved `__str_*` ones. The only module-level values are constants (`__str_wrap_nl`, the sed
  delimiters of `str.regex`) and the zsh cache `__str_regex_valid`.

- **Variants that override one helper.** Where only one step needs a faster shell feature, the default
  is written around a small helper (`__str_sub_take`) and the `.bash` file sources the default and
  redefines that helper, so the logic exists once.
- **No `$(printf)`.** `ord`, `chr`, `urlencode`, `urldecode` and the marker bytes of `regex`, `rematch` and
  `resub` format through `shlibs.printf` (lib/shlibs/DESIGN.md): `printf -v` in bash and zsh, a printf in
  shell code in `sh`. They used to have `.bash` and `.zsh` files only to swap `$(printf)` for
  `printf -v`; those were removed, and `sh` lost a subshell per call (`ord` 0.75 ms to about 0.24 ms).
- **No `${s/PAT/REP}` anywhere** (only `${s//PAT}` with an empty replacement in `stripall.bash` and
  `.zsh`, `${1//"SUB"}` in `count.bash`, and `${s//"SUB"/"REP"}` with both parts quoted in
  `replaceallsub.bash`). It differs between shells: a PAT from a variable that starts with `#` or `%` is an anchor in
  bash but literal in zsh; an unquoted `&` in REP is the matched text in bash 5.2+ (`patsub_replacement`);
  a quoted REP keeps its quote characters in bash 3.2; an empty PAT inserts REP in zsh; `*` does not match
  an empty value in bash 3.2. The POSIX `${s%%PAT*}` (what precedes the leftmost match) and `${s##PAT}`
  (drop the longest match there) behave the same everywhere, and `strip`, `replace` and `replaceall` are
  built on them. `strip.bash` used `${1/$2}` and anchored `#` and `%` patterns in bash 4+; it was removed.
  `${1//$2}` is safe: after `//` a `#` or `%` is literal. Literal text is different: `${s//"SUB"/"REP"}`,
  with SUB and REP *quoted variables*, was checked to be literal in bash 3.2, bash 5.3 and zsh 5.9 for
  `&`, `\&`, `\`, quotes, `$`, `*`, `[b]`, `#` and `%` (the bash 3.2 quote problem is quote characters
  written in the REP itself, not a quoted variable; a quoted REP is what turns `&` off in bash 5.2+).
  `str.replaceallsub` relies on that and still returns 1 itself for an empty SUB, which zsh would treat
  as an insertion.
- **`str.regex` default** exists because POSIX has no regular expressions. It marks the leftmost match
  with control characters through `sed -E`, retrying without `\1` when the regex has no group.
  `str.rematch` does the same with every group; the number of `(` in REGEX is an upper bound on the
  groups (some are escaped or in brackets) and is lowered until sed accepts the `\N` references.
  Where `[[ =~ ]]` exists the native versions are used, because a process per call is slow (docopt makes
  about 15 calls per parse).
- **Bad regex in zsh.** zsh's `[[ =~ ]]` returns 1 both for no match and for a regex that does not
  compile (bash returns 2). On a failed match `regex.zsh` checks the regex once, in a subshell, and keeps
  the answer in the associative array `__str_regex_valid`, so status 2 costs a fork only the first time.
  `rematch.zsh` asks `str.regex` on a failed match.
- **`str.resub` runs sed in every shell.** A native loop over `[[ =~ ]]` cannot find where each match
  starts: `BASH_REMATCH` gives the matched text, not its position, and the first occurrence of that text
  is not always the match (`ab$` in `abab`). Trailing newlines of S are lost.
- **`str.lt`** needs a process in `sh`: POSIX test(1) has no `<`. bash 4.1+ compares in the locale's
  collation, hence `local LC_ALL=C`.
- **`str.escape` in dash.** A backslash before `^` in a pattern that comes from a variable is kept as
  a literal backslash in dash, so `\^x` would not match `^x`. `^` is not a glob character there, so
  `escape.sh` leaves it alone; the default still escapes it for shells whose extended globbing gives
  it a meaning.
- **`str.words` and IFS.** The bash and default versions set IFS to white space for the split; `words.zsh`
  makes IFS local, because zsh's `${=1}` splits on the caller's IFS. It still assigns with `name=(...)`,
  because `set -A name --foo` drops a first word starting with `-`.
- **zsh:** an unquoted `$2` in `${1##$2}` is not a glob; `${~2}` makes it one. `$match` is unset, not empty,
  when a regex has no groups, and `"${match[@]}"` then gives one empty word. Nested expansions inside
  double quotes are scalars unless flagged `@`. The zsh functions that expand arrays set
  `localoptions noksharrays`, so they work under `shlibs.compat`.
- **Processes that remain in `sh`:** `lower`, `upper`, `capitalize`, `ieq` through `tr`, but only for
  text that is not ASCII; `lt`, `gt` through `expr`; `regex`, `rematch`, `resub` through `sed`; nothing
  else (`ord`, `chr`, `urlencode` and `urldecode` start no process in any shell). bash 3 runs the same
  default case functions. Use the native shells for hot paths.
- **`str._case` (internal), the ASCII case converter of the defaults.** `__str_case lower|upper S`
  leaves the result in `__str_case_r`, or returns 1 when S holds anything outside printable ASCII, tab
  and newline, and the caller then runs `tr` so the locale's letters (`É`, `ß`) convert as before. The
  letters are matched with explicit lists (`[ABC...Z]`), never `[A-Z]`, whose meaning follows the
  locale's collation; the set of accepted characters is quoted inside the bracket, so `]`, `!`, `^`,
  `-` and `\` are literal. In the ASCII whitelist, `-` comes first because ksh93u+ interprets it as
  a range operator when it appears between characters in a dynamically expanded bracket expression.
  Each pass copies everything up to the next letter to change in one
  expansion, so the cost grows with the letters changed, not the length. It replaced `printf | tr`
  (about 3 ms) for the `http.*` header names, which are lowered once per header in `sh` and bash 3.

## Tests

`test/unit/str/*.test.sh` (all shells; `sh` runs them against the default files and the `.sh` files
above). Each function that counts, cuts or matches characters has a `test_utf8_*` case with 2-, 3- and
4-byte characters and CJK text, with the same expected result in every shell; `lstrip` also checks a
text of 200 different characters, more than the 128 high bytes. Every case passes in every shell.

## str.split

The first version cut one part at a time off the rest of the string (`${rest%%"$d"*}`,
`${rest#*"$d"}`) and collected the parts with `set -- "$@" part`. Both copy the whole of something
on every part, the rest of the string and the list, so it was quadratic: 4000 parts of a 35 KB
string at `,` took 3.2 s in bash 5 and 4.9 s in bash 3.2 (of which the `set --` list growing alone
2.2 s and 4.5 s). That loop is still the fastest way for a short string, so the default keeps it up
to 512 characters, and takes a linear path above:

- **A one-character DELIM that is not a space, tab or newline:** field splitting, `IFS=DELIM` with
  globbing off (`shell.option.enable noglob`), in one step;
  a DELIM is added to the end first, since field splitting drops a last empty field.
- **Other DELIMs:** the string is cut at C, the first character of DELIM that is not a space or tab
  (by field splitting, or for a newline by reading the lines of a here-document), and the fragments
  are joined again: at each C the part of DELIM before it (spaces and tabs) must end the current
  part and the part after it must start what follows (`__str_split_decide`). No fragment holds a C,
  and the check is made as soon as there is as much text after the C as DELIM has after it, so on a
  match every C before the end of DELIM is part of it, which keeps the search left to right and
  non-overlapping. The fragments are moved into a `data.array` first: bash 3.2 copies a caller's
  positional parameters at every function call, and calling the merge helpers with thousands of
  fragments in `"$@"` made it quadratic again (4000 parts at `::`: 6.2 s).
- **A DELIM of spaces and tabs only:** no such C (white space in IFS merges runs of it), so the cut-off
  loop, with each part pushed as it is found; still quadratic in the copies of the rest.

Measured on macOS, 4000 parts (35 KB), ms; the first version in brackets:

| DELIM | bash 5.3 | bash 3.2 | sh | zsh |
|---|---|---|---|---|
| `,` | 3 (3200) | 20 (4900) | 66 | 1 |
| `::` | 360 | 496 | 1196 | 1 |
| newline | 89 | 126 | 475 | 1 |
| space | 1149 | 588 | 711 | 1 |

For a handful of parts (`a,b,c,d`) the default costs 90 to 200 us, a little more than the first
version (80 to 180 us), for the extra locals. Checked against Python's `str.split` on 400 short and
150 long (600 to 2000 characters, 7005 parts) random strings and delimiters (spaces, tabs, newlines,
glob characters, backslashes, multibyte characters, delimiters of one to three characters) in every
shell; the unit test covers each path with strings over 512 characters and has a perf test on 4000
parts.

