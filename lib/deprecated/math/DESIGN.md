<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/deprecated/math: integer and decimal arithmetic (deprecated)

This library moved from `lib/math` to `lib/deprecated/math`. Its public names stay `math.*`: when
`lib/math` is absent, `shlibs.import` finds these files under `lib/deprecated`. New code should use
lib/m (lib/m/DESIGN.md), which is exact and faster; the old tests at `test/unit/math` keep this
library covered.

Small arithmetic helpers that stay in the shell: no `awk`, `bc`, `expr`, subshell or process is
started by any function. Integers use the shell's own arithmetic; decimals are kept as fixed-point
integers with six decimal places. Every value-returning function takes the usual optional OUTVAR.

```sh
shlibs.import math
math.round 3.14159 2 r                    # 3.14
math.clamp 15 0 10 r                      # 10
math.average 2 4 6 r                      # 4
math.percent 1 4 r                        # 25
math.inrange .5 0 1 && echo 'in range'
```

## Numbers

A number is an optional `+` or `-`, then digits with at most one decimal point (a leading or trailing
dot is allowed: `.5`, `5.`), and optionally an exponent of at most two digits (`1.25e-3`, `-2E+2`).
No spaces, thousands separators, `nan`, `inf`, hex, empty sign or second dot. `math.isint` is stricter:
an optional sign and digits only, no dot or exponent.

Decimals are held as integers scaled by `10^6`, so the range of a value is about ±9·10^12 and six
decimal places are kept; an input with more than six fractional places is truncated toward zero on
conversion. Exponents are expanded by moving the decimal point before scaling. `math.round` works on
the input's digits directly, so it is exact for any number of places and is not limited by the
fixed-point range. Values too large for signed 64-bit shell arithmetic give status 1 (or 2 where the
argument itself is at fault).

Predicates (`math.isint`, `math.inrange`) return only a status. All other functions return a value
through OUTVAR, or print it followed by a newline. Status is 0 for success, 1 for a bad number, a
zero divisor or an unrepresentable result, and 2 for wrong arguments, `MIN > MAX` or a bad OUTVAR.
On status 1 a value-returning function empties OUTVAR, so a failed call never leaves a stale value
behind; print mode has nothing to clear. Min, max and clamp return the chosen argument exactly as it
was written (so `+05` stays `+05`); the other functions normalise their output (no leading zeros, no
trailing fractional zeros).

## API

| function | meaning |
|---|---|
| `math.abs X [OUTVAR]` | absolute value, keeping the way X was written |
| `math.round X DIGITS [OUTVAR]` | X to DIGITS places, halves away from zero; negative DIGITS round tens, hundreds, ... and the result has exactly DIGITS places |
| `math.floor` `math.ceil` `math.trunc X [OUTVAR]` | greatest integer ≤ X, smallest integer ≥ X, integer part towards zero |
| `math.sign X [OUTVAR]` | -1, 0 or 1 |
| `math.isint X` | status 0 for an integer literal |
| `math.modulo X DIV [OUTVAR]` | remainder with the sign of DIV: `-7 mod 3` is 2, unlike shell `%` |
| `math.clamp X MIN MAX [OUTVAR]` | X within [MIN, MAX]; status 2 when MIN > MAX |
| `math.clamp01 X [OUTVAR]` | X within [0, 1] |
| `math.inrange X MIN MAX` | status 0 when MIN ≤ X ≤ MAX (inclusive) |
| `math.lerp A B T [OUTVAR]` | A + (B - A) · T; T = 0 gives A, T = 1 gives B |
| `math.percent X TOTAL [OUTVAR]` | X as a percentage of TOTAL |
| `math.sum` `math.average` `math.median` `math.min` `math.max VALUES... [OUTVAR]` | aggregates; an even median is the mean of the two middle values |
| `math.gcd A B [OUTVAR]` | greatest common divisor, non-negative; `gcd 0 0` is 0 |
| `math.lcm A B [OUTVAR]` | least common multiple, non-negative; 0 when either is 0 |
| `math.pow BASE EXP [OUTVAR]` | BASE to EXP, integers -30 to 30; a negative exponent gives the reciprocal |
| `math.sqrt X [OUTVAR]` | integer square root (floor), for non-negative integers |
| `math.int64 DECIMAL [OUTVAR]` | the 64-bit value of an integer from -9223372036854775808 to 18446744073709551615: above 2^63-1 it wraps to the negative number with the same bits |
| `math.int64dle A B` | status 0 when the unsigned decimals A ≤ B (no leading zeros, at most 20 digits), 1 when A > B; compares two 9-digit halves so shell arithmetic never sees a value above 2^63. Used by `int64` and `uint64` |
| `math.int64hex HEX [OUTVAR]` | the same for up to 16 hex digits (optional `0x`): `ffffffffffffffff` is -1 |
| `math.uint64 X [OUTVAR]` | a signed 64-bit value read as unsigned, 0 to 18446744073709551615: the inverse of `math.int64` |
| `math.int64fix ARRAYVAR` | rewrite the elements that hold -9223372036854775808 so every shell reads them back |

The five aggregates accept either separate values (`math.average 1 2 3 r`) or the name of one
`data.array` (`math.average V r`). A trailing argument that is a valid variable name and not a number
is the OUTVAR; everything else is a value. In print mode a lone valid name that is a `data.array` is
still a value. Aggregate values must all be numbers.

## 64-bit values

`int64`, `int64hex`, `uint64` and `int64fix` are integer functions, not fixed-point: they exist so that
code needing all 64 bits (hashes, ciphers, binary formats) does not meet the shells' differences at
2^63 one module at a time. They give text that every shell's arithmetic reads back as the same 64
bits:

- **A literal above 2^63-1.** bash wraps it to the negative number with the same bits; zsh refuses it
  ("number truncated"); dash saturates it to 2^63-1. So `int64` builds such a number as ten times all
  but its last digit plus that digit, and `int64hex` joins two halves of at most eight digits with a
  shift, which wrap the same everywhere.
- **-2^63.** zsh cannot read the text `-9223372036854775808` back as a number, and dash reads a bare
  literal as -(2^63-1) (a variable holding the same text reads back as -2^63 on this dash build).
  So that one value is given as the expression `(-9223372036854775807-1)`, and `int64fix` rewrites
  it in an array that arithmetic has filled (zsh keeps array elements as text). The expression is
  meant to be expanded inside arithmetic, `$(( $v + 1 ))`: bash and zsh read a bare name holding an
  expression, dash reads a bare name only as a number.
- **Unsigned above 2^63-1.** No shell integer holds it, so `uint64` prints it in two parts: the value
  divided by ten, as (X >> 1 with the sign bit cleared) / 5, and the last digit.

They are for constants, tables and values converted once. A hot loop keeps the technique inline
(`data.bytes.fromhex.zsh` reads two 8-digit halves per step), because a call costs more than the step.
The former users — the SHA-384 round constants and initial value (`crypto/hash/sha384/bytes.bash`,
shared with `sha384.zsh`), the GHASH table in `crypto/aead/gcmseal.zsh`, and `data.bytes.pack` /
`unpack` for `q` and `Q` — now call lib/m: `m.fix.toword`, `m.fix.wordfix`, `m.fix.fromword` and
`m.fix.isvalid`. This deprecated library keeps these functions for its own tests.

These four do not use `_common` (whose imports are larger than they need), so crypto code can import
them alone.

## Files

`_common` holds the internals: `__math_isnum`, `__math_isint_literal`, `__math_parts` (expands signs
and exponents into sign, integer and fractional digit strings), `__math_inc_str` (decimal-string
carry), `__math_parse` (text to a scaled integer), `__math_format` (scaled integer back to text),
`__math_mulscaled` and `__math_divscaled` (products and quotients without overflow), `__math_args`
(argument splitting for aggregates), `__math_clear` (empty OUTVAR on status 1) and `__math_aggregate`
(their shared implementation). One file per public function defines `__math_<name>`; the only
per-shell variants are `int64fix.bash` and `int64fix.zsh` (one expansion instead of a loop). The
default `int64fix` walks a `data.array` with `data.array.length` / `get` / `set` and keeps its loop
variables local, so it works in dash without leaking globals. `__init__` imports the helpers and all
27 functions.

## Decisions

- **No subprocess and no floating point.** Shell arithmetic is signed 64-bit. Additive operations
  work on scaled integers directly. Products and quotients of two scaled values would overflow at
  ordinary magnitudes, so `mulscaled` divides both operands by 1000 before multiplying (the product
  of the reduced operands is the scaled answer), and `divscaled` keeps full precision while the
  numerator is small and reduces it by 1000 above that. `lerp`, `percent` and `pow` use these, so
  they keep about three reliable decimal places for large inputs; the other functions keep six.
- **`round` is text-based.** Digits are padded, the first discarded digit decides the direction,
  and `__math_inc_str` carries the increment through `9.99` to `10.00`. Rounding is half away from
  zero in both directions, which is what "round to places" means here; it deliberately differs from
  awk's `%.*g`, which rounds to significant figures and uses round-half-to-even. DIGITS 0 gives an
  integer, a positive DIGITS gives exactly that many decimal places, and a negative DIGITS gives an
  integer with the last DIGITS digits zeroed (or bumped by one).
- **No global state.** Helpers hand results back through caller-named variables and their status;
  the globals they set are the prefixed `__math_p_*`, `__math_last`, `__math_out`, `__math_n`,
  `__math_ms_r`, `__math_ds_r` and the shared `__math_i_neg` / `__math_i_d`, all written and read
  within one call. Function work variables are `local`, including `int64fix`'s loop counters.
  Aggregates stream separate numbers straight through positional parameters; only median and array
  input need a temporary `data.array`, which is local and undeclared before returning, including on
  error paths.
- **Validation before arithmetic.** Every function checks its argument count and OUTVAR name first,
  then empties OUTVAR, then parses numbers and computes. A bad OUTVAR never reaches `eval` (it is
  checked with `shlibs.isvarname`); a bad value returns 1 with OUTVAR empty.
- **Leading zeros are stripped** before any number reaches `$(( ))`, because bash and dash read
  `010` as octal while zsh reads it as decimal. `__math_isint_literal`, `__math_parse`, `gcd`, `lcm`
  and `sqrt` all normalise first. The same applies to exponents and the exponent of `pow`.

Gotchas:

- zsh does not word-split unquoted variables; no math function relies on splitting. The only
  indirect expansions (`eval "__ma_o=\${$__ma_i}"` and its like in `__math_aggregate`) use a
  numeric loop index.
- zsh substring offsets with a variable named `i` or `s` are unreliable, so all digit cutting uses
  the portable `${s%?}` and `${s#?}` forms.
- `__math_parts` sets `__math_p_sign` to an empty string for positives and `-` for negatives: the
  sign is never `+`, so results do not acquire a leading plus.
- `data.array.local` is an alias for `local -a` in bash and zsh and a function that clears a global
  emulated array in sh; calling `data.array.undeclare` makes the sh case leave no array behind.

Tests: `test/unit/math` has one test file per module, each with a `test_perf`. They check values,
rounding boundaries (halves, negative digits, carries), negative divisors and bounds, exponents,
leading zeros, array inputs, print mode, every status, and bad OUTVAR names under all four shells,
including real dash (`sh`). The sh perf figures are well inside the existing budgets: the slowest
are `math.median` 1238 us (budget 10000) and `math.sum` 434 us (budget 5000).
