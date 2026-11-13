# lib/str: string functions

Every function prints its result (strings in, strings out; a subshell costs about 750 us in bash, so
hot code should not call these in a loop through `$(...)`). The file with no extension works in every
POSIX shell; `.bash` and `.zsh` exist only where the shell can do it faster or the default needs a
process. When two variants exist they must behave identically.

| function | default (POSIX) | faster variants | notes |
|---|---|---|---|
| `str.lower S`, `str.upper S` | `tr` (a process) | `.bash` (`${1,,}`, `${1^^}`), `.zsh` (`${(L)1}`, `${(U)1}`) | bash 3 uses `tr`: case conversion needs bash 4 |
| `str.trim S` | parameter expansion | none needed | removes leading and trailing white space |
| `str.lstrip S PAT`, `str.rstrip S PAT` | `${1##$2}`, `${1%%$2}` | `.zsh` (`${~2}`: zsh does not treat `$2` as a glob otherwise) | removes the longest match of the glob PAT from the start or end |
| `str.strip S PAT`, `str.stripall S PAT` | loop over positions (POSIX has no `${s/pat}`) | `.bash` (`${1/$2}`, `${1//$2}`), `.zsh` | first match, or every non-overlapping match; longest match at each position |
| `str.trimquotes S` | loop | `.bash` (`${1//\'}`), `.zsh` sources it | removes every `'` and `"` |
| `str.split S DELIM` | loop with `case` | none | prints the parts one per line; DELIM is literal text, not a pattern; empty parts are kept (`a,,b`; a trailing DELIM gives a trailing empty part); an empty DELIM gives the whole string |
| `str.urlencode S` | loop; sets `LC_ALL=C` and restores it | none | encodes every byte except `A-Za-z0-9.~_-` as `%XX`; UTF-8 is encoded byte by byte; a high byte can come out sign-extended in dash, so the low byte of the hex is used |
| `str.urldecode S` | loop with `$((0x..))` and an octal `printf` escape | none | `+` becomes a space; `%XX` is decoded; a `%` not followed by two hex digits is left alone |
| `str.regex S RE [OUTVAR]` | `sed -E` (two processes) | `.bash`, `.bash3` (`[[ =~ ]]`, `BASH_REMATCH`), `.zsh` (`$match`) | extended regex; stores capture group 1 (empty if none) in OUTVAR or prints it; status 0 match, 1 no match, 2 bad OUTVAR or regex |
| `str.words S ARRAYVAR` | splits and calls `array.declare` | `.bash`, `.bash3`, `.zsh` build the native array | splits on white space; the result is an `array.*` array, which is a native array in bash, bash 3 and zsh |

## Decisions and limits

- **`str.regex` default** exists because POSIX has no regular expressions. It marks the leftmost match
  with control characters through `sed -E`, retrying without `\1` when the regex has no group.
  The subject must be a single line; `^` and `$` match per line. Where `[[ =~ ]]` exists the native
  versions are used, because a process per call is slow (docopt makes about 15 calls per parse).
- **`str.words` and arrays:** the result is an `array.*` array (see lib/array/DESIGN.md), so callers
  read it with `array.get` or, in bash-family code such as docopt, natively. `lib/str/__init__` imports
  `array` for it.
- **zsh:** an unquoted `$2` in `${1##$2}` is not a glob; `${~2}` makes it one. `set -A name --foo` drops
  a first word starting with `-`, so the zsh version assigns with `name=(...)`.
- A subshell-free call is possible for none of the POSIX-default functions that use `tr`, `sed` or
  `date`; use the native variants' shells for hot paths.

## Tests

`test/unit/str/*.test.sh` (all shells) and `test/posix/str.sh` (the defaults, plus `time.date`), run by
`test/unit/str/posix.test.sh` under dash, ksh, the system sh, `bash --posix` and zsh in sh emulation.
