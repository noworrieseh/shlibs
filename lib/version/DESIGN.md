<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/version: version numbers

Validate, take apart, compare, sort and bump version numbers, test them against ranges, and find one
in a program's `--version` text. The common question, "is this 5.0.0 or higher?":

```sh
shlibs.import version
version.atleast 4.3.2 5.0.0 || echo "needs 5.0.0 or later"          # status 1: 4.3.2 is lower
version.extract "$(git --version)" v && version.satisfies "$v" '>=2.30 <3' || echo "git 2.30+ needed"
```

## What a version is

An optional `v` or `V`, one or more dot-separated numbers, then optionally `-PRERELEASE` and `+BUILD`,
each dot-separated identifiers of `[0-9A-Za-z-]`: `5`, `4.3`, `4.3.2`, `1.2.3.4`, `v1.0.0-rc.1+b5`. It is
a superset of SemVer 2.0.0, so the loose forms tools print (`5.9`, `1.2.3.4`, `v2`) work as well as
strict SemVer; `version.issemver` checks the strict form. Spaces, `x` wildcards and anything else make it
not a version (status 2 from every function but the `is*` checks).

## Order

- Numbers compare numerically and may be of any length (no overflow, no octal: `010` = `10`,
  `08` = `8`); `4.10` > `4.9`.
- A missing number is 0: `4.3` = `4.3.0` = `4.3.0.0`; `4.3.0.1` > `4.3`.
- A `v` in front is ignored; build metadata (`+...`) is ignored: `1.0.0+a` = `1.0.0+b`.
- With equal numbers, a prerelease is lower than the release, and prereleases follow SemVer 2.0.0:
  identifier by identifier, numeric ones numerically, others in ASCII order, numeric before
  alphanumeric, a shorter list first: `1.0.0-alpha < 1.0.0-alpha.1 < 1.0.0-alpha.beta < 1.0.0-beta <
  1.0.0-beta.2 < 1.0.0-beta.11 < 1.0.0-rc.1 < 1.0.0`.

## API

`OUTVAR` is the name of a variable to assign; without it the result is printed.

| function | meaning |
|---|---|
| `version.isvalid VERSION` | status 0 if VERSION is a version (above), 1 if not |
| `version.issemver VERSION` | status 0 if strict SemVer 2.0.0: exactly three numbers, no `v`, no leading zeros in them or in a numeric prerelease identifier |
| `version.compare A B [OUTVAR]` | `-1`, `0` or `1` |
| `version.eq` `ne` `lt` `le` `gt` `ge A B` | status 0 if A `=` `!=` `<` `<=` `>` `>=` B, 1 if not |
| `version.atleast VERSION MINIMUM` | `version.ge`, named for the common check |
| `version.between VERSION LOW HIGH` | status 0 if LOW <= VERSION < HIGH (the high end not included; a prerelease of HIGH is lower than HIGH, so it is in: `^4` leaves it out) |
| `version.satisfies VERSION RANGE` | status 0 if VERSION is in the npm-style RANGE (below) |
| `version.major` `minor` `patch VERSION [OUTVAR]` | one number, without leading zeros; 0 when VERSION has fewer |
| `version.prerelease` `build VERSION [OUTVAR]` | the part after `-` or `+`; status 1 when there is none |
| `version.core VERSION [OUTVAR]` | the numbers as written: `v1.02.3-rc+b` gives `1.02.3` |
| `version.parts VERSION ARRAY` | the numbers into an `data.array.*` array, padded to three: `4.3` gives `(4 3 0)` |
| `version.parse VERSION MAP` | every part in one pass, into a `data.map` map: `major` `minor` `patch` (without leading zeros, 0 when missing), `core`, `prerelease`, `build` (empty when none), `prefix` (`v`, `V` or empty); MAP is declared, or emptied when it is already a map; left alone when VERSION is not a version |
| `version.normalize VERSION [OUTVAR]` | no `v`, no leading zeros, at least three numbers: `v4.03` gives `4.3.0`; prerelease and build kept |
| `version.bump VERSION major\|minor\|patch [OUTVAR]` | the next version: `4.3.2 minor` gives `4.4.0`; a prerelease of the target is released (`2.0.0-rc.1 major` gives `2.0.0`); a `v` is kept, extra numbers are kept and zeroed |
| `version.sort [-r] ARRAY` | sort an `data.array.*` array of versions in place, lowest first (`-r` highest), stable |
| `version.max` `min ARRAY [OUTVAR]` | the highest or lowest element (the first of equal ones); status 1 for an empty array |
| `version.extract TEXT [OUTVAR]` | the first version in TEXT: `"GNU bash, version 5.3.15(1)-release"` gives `5.3.15`; status 1 when there is none |

Status: 0 true or ok; 1 false, or nothing there (no prerelease, empty array, no version in TEXT: OUTVAR
is set to empty); 2 when an argument is not a version, RANGE cannot be read, or for wrong arguments
or a bad OUTVAR.

## Ranges (`version.satisfies`)

The npm (node-semver) notation, which also covers the plain comparisons other tools use:

| range | means |
|---|---|
| `>=4.3` `>4.3` `<5` `<=5.1` `=4.3.2` `==4.3.2` `!=4.3.2` | comparisons; the operator may stand apart (`>= 4.3`) |
| `4.3.2` | a bare full version is `=` |
| `4` `4.x` `4.3.*` `*` `x` `""` | x-ranges: `4.x` is `>=4.0.0 <5.0.0-0`; `*` and the empty range are every version |
| `~4.3.2` `~4.3` `~4` | `>=4.3.2 <4.4.0-0`, `>=4.3.0 <4.4.0-0`, `>=4.0.0 <5.0.0-0` |
| `^4.3.2` `^0.3.2` `^0.0.3` `^0.x` | the left-most non-zero number stays: `<5.0.0-0`, `<0.4.0-0`, `<0.0.4-0`, `<1.0.0-0` |
| `4.3 - 5.1` | `>=4.3.0 <5.2.0-0`; a full upper end is `<=` |
| `>=4.3 <5`, `>=4.3, <5` | all of them |
| `^1.2 \|\| ^2 \|\| >=4` | any of them |

A partial version in a comparison stands for its whole range: `>4.3` is `>=4.4.0`, `<=4.3` is
`<4.4.0-0`. Upper ends made from a partial version, `~` or `^` end below the prereleases of the next
version (`-0` is the lowest prerelease), so `^4` is not met by `5.0.0-rc.1`. One difference from
npm: npm leaves prerelease versions out of a range unless the range names a prerelease of the same
numbers; here a prerelease version is compared like any other (`4.5.0-beta` satisfies `^4.2`). Not
supported (status 2): `~>` (Ruby), `===`, and spaces inside a version.

## Files

One file per function, the same in every shell: no process and no per-shell variant. `_common` holds the
internal helpers: `__version_split VERSION [CORE PRE BUILD PREFIX]` (validation, and the parts into the
variables named), `__version_cmp` and `__version_cmpparsed` with the number, prerelease and identifier
comparisons under them, `__version_test` (the six predicates), `__version_inc` (add one to a string of
digits of any length), `__version_strip0` and `__version_pad` (numbers without leading zeros, padded to
three). `satisfies` has its range reader in the same file, `extract` its identifier reader.

## Decisions

- **No process anywhere.** `test(1)` has no string ordering in POSIX (lib/str's `str.lt` runs `expr`),
  but identifiers are limited to `[0-9A-Za-z-]`, so they are compared through their position in a
  string of those characters in ASCII order (`__V_ORD`). Numbers of up to 18 digits go to `test -lt`;
  longer ones are compared by length and then nine digits at a time, with a `1` in front of each chunk
  so that `$(( ))` neither overflows nor reads a leading `0` as octal.
- **No global state.** Every function keeps its working values in `local`s and hands results back only
  through its exit status and the variables its caller names (assigned with `eval`, so a caller's own
  locals receive them). A parsed version travels as two values, its core and its prerelease (empty when
  there is none: `1.0-` is not a version), so `satisfies` parses its VERSION once and compares the parts
  with each bound. Each function's locals carry a prefix of its own (`__vs_` in `__version_split`,
  `__vcm_` in `version.compare` ...) so that no local hides a variable a caller passes in. A test
  (`isvalid.test.sh`) calls every function and checks that no variable is left behind. `local` is
  used in these default files: see "File naming rule" in AGENTS.md.
- **Loose and strict.** Tools print `5.9`, `1.2.3.4` and `v2`, so every function takes the loose form,
  and `issemver` is a separate check rather than a mode.
- **`version.extract`** takes a number only at the start of a word (after a character that is not a
  letter or digit, or after such a `v`), so the `86` of `x86` and the `64` of `arm64` are skipped;
  a dotted number is preferred to a single one. `-PRERELEASE` and `+BUILD` right after the numbers are
  kept when they start with a letter or digit (`5.3.15(1)-release` stops at the `(`).
- **`between` is half-open** (`LOW <= V < HIGH`), the usual way to ask for "4.x".
- **Speed.** About 35 us for `isvalid`, 100 to 250 us for a comparison or a part, about 1 ms for a range
  of a few comparators, in every shell (bash 5.3, bash 3.2, zsh 5.9, sh on an M-series Mac): plenty for
  checking requirements, slow for sorting thousands of versions.

Tests: `test/unit/version` (`atleast.test.sh` holds the predicates and `between`; `parts.test.sh` the
part functions). The `dash` target runs `/bin/dash` against the portable defaults; all of them pass.
