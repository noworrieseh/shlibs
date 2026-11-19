# lib/data/float

Floating numbers for shell scripts: exact decimal text arithmetic and IEEE-754
binary32/binary64 conversions. Everything is pure shell: no `awk`, `bc`, `expr`,
subshell or other process is started, so it works in bash 3.2, bash 5, zsh and
POSIX sh.

## Representation

A finite decimal is held as a sign, a non-negative integer digit string `D` and
a decimal exponent `E`: `value = sign * D * 10^E`. The parser accepts
`[+-]?DIGITS[.DIGITS]?([eE][+-]?DIGITS)?`; `.5` and `5.` are valid. Leading
zeros are dropped, trailing zeros are folded into `E`, and zero keeps its sign
so `-0` survives a round trip. Exponents are limited to `10000` in size; output
is always plain decimal text, never scientific notation.

Arithmetic is done with a small private big-integer layer (`_bigint`). Numbers
are handled in nine-digit chunks: bash 3.2 makes repeated `${s#"${s%?}"}`
prefix searches quadratic, while `${s: -9}` and `${s%?????????}` stay cheap.
`_common` parses, normalises, formats and scales decimal parts; `_ieee` converts
between the decimal parts and IEEE-754 bits.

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
there are no per-shell variants because the chunk code is portable. `lib/data/__init__`
imports the library.

## Tests

`test/unit/data/float/*.test.sh` covers decimal syntax, normalisation, the four
operations, comparison, rounding, signed zero, NaN/Inf, binary32/64 boundaries
(smallest subnormal, largest finite, overflow), byte order and usage errors. A
47-case IEEE-754 oracle was also checked against Python's `struct` and `decimal`
modules in bash 5, bash 3.2, zsh and sh, with no failures; no Python code is used
by the library.

## Performance

Best-of-three `assert_perf` figures from
`test/run.sh -v -s 'bash bash3 zsh sh' data.float`, slowest shell (sh in every
case) and budget in us/call:

| function | measured | budget |
|---|---:|---:|
| `isvalid` | 203 | 1000 |
| `normalize` | 607 | 2500 |
| `compare` | 3715 | 15000 |
| `add` | 5909 | 20000 |
| `sub` | 5048 | 25000 |
| `mul` | 2554 | 10000 |
| `div` | 50246 | 250000 |
| `round` | 795 | 5000 |
| `abs` | 553 | 2500 |
| `neg` | 464 | 2500 |
| `tobits` | 38284 | 200000 |
| `frombits` | 24358 | 100000 |
| `tobytes` | 38753 | 200000 |
| `frombytes` | 24594 | 100000 |

The sh figures are the portable code path; the same functions cost 111 to
18850 us/call in bash 5 and 107 to 16108 us/call in zsh for the same inputs.
The budgets leave roughly four times the slowest measured cost for a slower
machine, as `TEST_PERF_SCALE` is not applied inside individual test files.
