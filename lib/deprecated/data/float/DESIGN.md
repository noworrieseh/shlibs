<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/deprecated/data/float (deprecated)

This library moved from `lib/data/float` to `lib/deprecated/data/float`. Its public names stay
`data.float.*`: when the old path is absent, `shlibs.import` finds these files under
`lib/deprecated`. `shlibs.import data` no longer loads it. New code should use lib/m
(lib/m/DESIGN.md); the old tests at `test/unit/data/float` keep this library covered.

Floating numbers for shell scripts: exact decimal text arithmetic and IEEE-754
binary32/binary64 conversions. Everything is pure shell: no `awk`, `bc`, `expr`,
subshell or other process is started, so it works in bash 3.2, bash 5, zsh and
POSIX sh, including real `/bin/dash`.

## Representation

A finite decimal is held as a sign, a non-negative integer digit string `D` and
a decimal exponent `E`: `value = sign * D * 10^E`. The parser accepts
`[+-]?DIGITS[.DIGITS]?([eE][+-]?DIGITS)?`; `.5` and `5.` are valid. Leading
zeros are dropped, trailing zeros are folded into `E`, and zero keeps its sign
so `-0` survives a round trip. Exponents are limited to `10000` in size; output
is always plain decimal text, never scientific notation.

Arithmetic is done with a small private big-integer layer (`_bigint`). Numbers
are handled in nine-digit chunks: bash 3.2 makes repeated `${s#"${s%?}"}`
prefix searches quadratic, while cutting a chunk with `${s%?????????}` stays
cheap. The chunk cuts use only parameter expansion (`${s#"$rest"}` for the last
nine digits, `${s%"$rest"}` for the first nine), and leading zeros are removed
with `${s#"${s%%[!0]*}"}` before a chunk reaches `$(( ))`: dash has neither
`${s: -9}` nor `10#` arithmetic, and reads `010` as octal. `_common` parses,
normalises, formats and scales decimal parts; `_ieee` converts between the
decimal parts and IEEE-754 bits.

## Functions

Every value-returning function takes an optional OUTVAR as its last argument;
without it the result is printed. Status: 0 success, 1 not found or divide by
zero, 2 usage or invalid input.

| function | meaning |
|---|---|
| `data.float.isvalid X` | status only: is X a finite decimal float? |
| `data.float.normalize X [OUT]` | canonical plain decimal (`0012.500` → `12.5`) |
| `data.float.compare A B [OUT]` | `-1`, `0` or `1` |
| `data.float.add A B [OUT]` | sum |
| `data.float.sub A B [OUT]` | difference |
| `data.float.mul A B [OUT]` | product |
| `data.float.div A B [OUT]` | quotient, rounded to `DATA_FLOAT.DIV_DIGITS` significant digits |
| `data.float.round X DIGITS [OUT]` | round halves away from zero to DIGITS decimal places |
| `data.float.abs X [OUT]`, `data.float.neg X [OUT]` | sign changes |
| `data.float.tobits X 32\|64 [OUT]` | IEEE-754 bits as 8 or 16 lower-case hex digits |
| `data.float.frombits HEX 32\|64 [OUT]` | decimal text for those bits |
| `data.float.tobytes X 32\|64 OUTARRAY [be\|le]` | the bits as a `data.array.*` byte array |
| `data.float.frombytes ARRAYVAR 32\|64 [be\|le] [OUT]` | decimal text for the bytes |

`data.float.div` keeps 16 significant digits by default. Change it with
`shlibs.set DATA_FLOAT.DIV_DIGITS N` or `SHLIBS_CFG_DATA_FLOAT_DIV_DIGITS=N`;
the accepted range is 1 to 1000. Rounding of a division is to nearest, with
ties handled on the retained digit; `data.float.round` uses halves away from
zero, like `math.round`.

## IEEE-754

Encoding converts the decimal to an exact `N/Q` ratio, normalises it to
`2^e <= N/Q < 2^(e+1)`, and rounds the significand to nearest, ties to even.
Values above the largest finite exponent become `inf`; below the smallest
subnormal they become zero. Decoding is exact: the significand times `2^e` is
expanded to decimal with powers of five and printed in full, so
`3fc00000` gives `1.5` and `4048f5c3` gives
`3.1400001049041748046875`. It is not a shortest-representation printer.

`nan`, `inf` and `-inf` are accepted by `tobits` and produced by `frombits`;
NaN is canonical (`7fc00000` / `7ff8000000000000`). Negative zero is preserved
in both directions. Byte order defaults to big-endian (`be`); `le` reverses the
four or eight bytes. `frombytes` accepts a third argument of `be` or `le` as
the endian, otherwise it is the OUTVAR, and restores the array after a
temporary reverse.

## Files

`_bigint` has add, subtract, multiply, divide/remainder, compare, power and
int conversion for non-negative decimal strings. `_common` has parse,
normalise, format, scaling, magnitude add/subtract, quotient rounding and
emit helpers. `_ieee` has encode and decode. Each public function has one file;
there are no per-shell variants because the chunk code is now portable in every
shell. The dash port also replaced `big_norm`'s per-character zero strip with
one prefix removal, which made the whole library faster (see the table below).
`lib/data/__init__` imports the library.

## Tests

`test/unit/data/float/*.test.sh` covers decimal syntax, normalisation, the four
operations, comparison, rounding, signed zero, NaN/Inf, binary32/64 boundaries
(smallest subnormal, largest finite, overflow), byte order and usage errors. The
tests now run under all four shells, including real dash (`dash`); the earlier
47-case IEEE-754 oracle was checked against Python's `struct` and `decimal`
modules with no failures, and no Python code is used by the library.

## Performance

Best-of-three `assert_perf` figures from
`test/run.sh -v -s 'bash bash3 zsh sh' data.float`, in us/call after the dash
port. "Slowest" is the worst of the four shells (bash 3.2 in every case); the
dash column is the portable code path:

| function | slowest | sh (dash) | budget |
|---|---:|---:|---:|
| `isvalid` | 178 | 56 | 1000 |
| `normalize` | 574 | 177 | 2500 |
| `compare` | 1917 | 1374 | 10000 |
| `add` | 2718 | 1824 | 15000 |
| `sub` | 3012 | 1664 | 15000 |
| `mul` | 1611 | 854 | 10000 |
| `div` | 23355 | 17741 | 100000 |
| `round` | 530 | 203 | 2500 |
| `abs` | 445 | 172 | 2500 |
| `neg` | 377 | 112 | 2500 |
| `tobits` | 15706 | 13347 | 100000 |
| `frombits` | 7723 | 7303 | 50000 |
| `tobytes` | 18526 | 13163 | 100000 |
| `frombytes` | 8065 | 7618 | 50000 |

These replace the earlier figures (where `dash` meant bash in POSIX mode and the
slowest costs were 203 to 50246 us/call). The one-shot zero strip in `big_norm`
and the removal of `10#` are the main gains; the budgets leave about four to six
times the slowest measured cost, as `TEST_PERF_SCALE` is not applied inside
individual test files.
