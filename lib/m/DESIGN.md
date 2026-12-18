<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/m: one math library

`m` is a single library for numbers in shell scripts: exact decimals, integers of any size, the
fixed-width integers i8 to u64 with checked, wrapping or saturating arithmetic, and the IEEE 754
binary floats f16, bf16, f32 and f64. It is pure shell: no `awk`, `bc`, `expr`, subshell or other
process, in bash 3.2 to 5, zsh and sh. It replaces the libraries now under `lib/deprecated/math` and
`lib/deprecated/data/float` without sourcing or changing them. Both keep their old public names and
stay for their own tests; no shlibs module calls either one now (see "Relation to the deprecated math
libraries").

```sh
shlibs.import m                                   # or m.int, m.fix, m.float, or one function
m.add 0.1 0.2 r                                   # 0.3        (exact)
m.div 1 3 r                                       # 0.3333333333333333 (m.digits significant digits)
m.round 0.005 2 r                                 # 0.01       (half away from zero, exactly 2 places)
m.pow 2 100 r                                     # 1267650600228229401496703205376
m.int.powmod 4 13 497 r                           # 445
m.fix.add i8 127 1 r                              # status 1: overflow
m.fix.add_wrap i8 127 1 r                         # -128
m.fix.mul_sat u8 20 20 r                          # 255
m.fix.toword u64 18446744073709551615 r           # -1, the shell word with those 64 bits
m.float.add f64 0.1 0.2 r                         # 0.30000000000000004
m.float.tobits f32 1.5 r                          # 3fc00000
m.float.add f64 0x3fb999999999999a 0x3fc999999999999a r   # 0x3fd3333333333334 (bits in, bits out)
```

Every value-returning function takes the usual optional OUTVAR last and prints the value without
it. Status: 0 success; 1 for a valid input that has no result (divide by zero, a checked overflow,
`m.sqrt -1`, a result longer than `m.maxdigits`, NaN in `m.float.cmp`); 2 for a usage error, which
includes text that is not a number of the family (GUIDE.md's rule). Unless the status is 0 the
OUTVAR is emptied, so a failed call never leaves a stale value. Predicates (`isvalid`, `isint`)
return 0 or 1.

## Families

### Decimals: m.*

A decimal is `[+-] digits [. digits] [e|E [+-] digits]`. `.5` and `5.` are allowed, and an
exponent has at most 9 significant digits. Values have no size limit apart from `m.maxdigits`.
There is no negative zero: `-0` is 0 and a zero result prints `0`. Results are in canonical form:
no leading zeros, no trailing fractional zeros, no `+`. They are plain while that needs at most
`m.plain` padding zeros (`1e20` is `100000000000000000000`, `1e-6` is `0.000001`), and scientific
past that (`1e21`, `1.5e-25`).

| function | meaning |
|---|---|
| `m.add A B`, `m.sub`, `m.mul` | exact |
| `m.div A B` | `m.digits` significant digits (default 16), half to even; exact when it fits (`1 / 8` is `0.125`); 1 for a zero B |
| `m.mod A B`, `m.rem A B` | exact remainder with the sign of B (floored: `-7 mod 3` is 2), or of A (truncated, as shell `%`) |
| `m.pow X N` | integer N: exact when N >= 0, `1 / X^-N` rounded as `m.div` when N < 0 |
| `m.sqrt X` | `m.digits` significant digits, half to even; exact when it fits |
| `m.round X PLACES` | half away from zero, printed with exactly PLACES places (`m.round 1.5 3` is `1.500`); negative PLACES rounds tens, hundreds ... |
| `m.quantize X PLACES MODE` | the same with MODE: `half_even half_up half_down up down floor ceil` |
| `m.roundsig X N` | N significant digits, half to even |
| `m.floor X`, `m.ceil`, `m.trunc` | integers |
| `m.cmp A B` | -1, 0 or 1 (`1.50` equals `1.5e0`) |
| `m.abs X`, `m.neg`, `m.sign`, `m.normalize` | canonical forms; `m.sign` gives -1, 0 or 1 |
| `m.min VALUE... [OUT]`, `m.max` | the value chosen, exactly as written (`+05` stays `+05`) |
| `m.clamp X MIN MAX` | the same; status 2 when MIN > MAX |
| `m.sum VALUE... [OUT]`, `m.average` | exact sum; mean rounded as `m.div` |
| `m.isvalid X`, `m.isint X` | predicates; `m.isint 1e3` and `m.isint 2.0` are true |

The variadic functions treat a last argument that is a variable name as the OUTVAR (no decimal is
a name).

### Integers: m.int.*

An integer is a decimal whose value is an integer (`12`, `-0`, `1e3`, `2.0`). Sums, products,
powers, comparisons and signs are the decimal functions, because an integer is a decimal. `m.int`
adds the operations that only make sense for integers:

| function | meaning |
|---|---|
| `m.int.div A B`, `m.int.rem` | truncated division and its remainder (C, shell): `-7 div 2` is -3, rem -1 |
| `m.int.fdiv A B`, `m.int.mod` | floored division and its remainder (Python's `//` and `%`): -4 and 1 |
| `m.int.gcd A B`, `m.int.lcm` | never negative; `gcd 0 0` is 0 |
| `m.int.isqrt X` | floor of the square root, any size |
| `m.int.powmod B E M` | `B^E mod M` in `[0, M)`, square and multiply |
| `m.int.tohex X`, `m.int.fromhex HEX` | any size, with a sign (`-ff`); `fromhex` takes an optional `0x` |
| `m.int.isvalid X` | predicate |

### Fixed-width integers: m.fix.*

The first argument is the TYPE: `i8 i16 i32 i64` (two's complement) or `u8 u16 u32 u64`. A value
is a decimal integer literal in the type's range, or `0x` and at most BITS/4 hex digits, read as the
type's bit pattern (`0xff` is 255 as u8 and -1 as i8). Any other text, including a literal out of
range, is status 2. Results are decimal text.

| function | meaning |
|---|---|
| `m.fix.add TYPE A B`, `sub`, `mul`, `neg TYPE X`, `abs` | checked: status 1 when the result is outside the type |
| `..._wrap` (`m.fix.add_wrap` ...) | modulo 2^BITS, as C's unsigned arithmetic and Rust's `wrapping_*` |
| `..._sat` (`m.fix.mul_sat` ...) | limited to the type's range |
| `m.fix.div TYPE A B`, `rem` | C division (towards zero) and remainder; 1 for a zero B and for MIN / -1 |
| `and or xor TYPE A B`, `not TYPE X` | on the bit pattern |
| `shl shr rotl rotr TYPE X N` | N from 0 to BITS - 1; `shr` is arithmetic for signed types, logical for unsigned |
| `popcount clz ctz bswap TYPE X` | bit counts (`clz` and `ctz` of 0 are BITS) and byte reversal |
| `m.fix.from TYPE X` | any integer, checked against the type (status 1 outside it) |
| `m.fix.cast TYPE X` | any integer reduced modulo 2^BITS (`cast u8 300` is 44, `cast i8 200` is -56) |
| `m.fix.sat TYPE X` | any integer limited to the range |
| `m.fix.min TYPE`, `m.fix.max TYPE` | the range |
| `m.fix.tohex TYPE X` | exactly BITS/4 lower-case digits, two's complement, no prefix |
| `m.fix.toword TYPE X` | text that every shell's arithmetic reads back as the same 64 bits (`u64 18446744073709551615` is `-1`; -2^63 is the shell's word form below); replaces `math.int64` and `math.int64hex` |
| `m.fix.fromword TYPE WORD` | the reverse; replaces `math.uint64` |
| `m.fix.wordfix ARRAY` | rewrite -2^63 elements of a data.array to that shell's word form; replaces `math.int64fix` |
| `m.fix.isvalid TYPE X` | predicate |
| `m.fix.expr OP TYPE A [B]` | the shell arithmetic expression for OP (`add_wrap sub_wrap mul_wrap neg_wrap and or xor not shl shr rotl rotr`) on the operand expressions A and B, to paste into your own `$(( ))` (see "Speed for crypto") |
| `m.fix.add_fast TYPE A B OUT`, `sub_fast mul_fast neg_fast and_fast or_fast xor_fast not_fast shl_fast shr_fast rotl_fast rotr_fast` | wrapping, on shell words (as `m.fix.toword` gives them), with no checks at all: the shlibs `_fast` convention. OUTVAR is required |

### Binary floats: m.float.*

The first argument is the FMT: `f16` (binary16), `bf16` (bfloat16), `f32` (binary32) or `f64`
(binary64). A value can be written four ways:

- a decimal (rounded correctly to the nearest value of FMT, ties to even)
- a C99 hex-float (`0x1.8p+3`)
- `0x` and exactly FMT's bits in hex (`0x3fc00000` for f32)
- `nan`, `inf` or `infinity` (any case, signed)

Arithmetic follows IEEE 754 for zeros, infinities and NaN: `1 / 0` is `inf`, `0 / 0` and
`sqrt(-1)` are `nan`, `x - x` is `+0`, and `sqrt(-0)` is `-0`. None of these is an error.

| function | meaning |
|---|---|
| `m.float.add FMT A B`, `sub`, `mul`, `div` | correctly rounded to nearest, ties to even |
| `m.float.sqrt FMT X`, `neg`, `abs` | the same; `neg` and `abs` change only the sign |
| `m.float.cmp FMT A B` | -1, 0 or 1 (`-0` equals `0`); status 1 when either is NaN (unordered) |
| `m.float.tobits FMT X` | the bits, W/4 lower-case hex digits, no prefix (NaN is the canonical quiet NaN) |
| `m.float.todec FMT X` | the shortest decimal that reads back as the same value (`todec f32 0.1` is `0.1`) |
| `m.float.tohex FMT X` | normalised C99 hex-float (`0x1.999999999999ap-4`; subnormals too: `0x1p-1074`) |
| `m.float.exact FMT X` | the exact decimal value (`exact f32 0.1` is `0.100000001490116119384765625`) |
| `m.float.class FMT X` | `zero`, `subnormal`, `normal`, `inf` or `nan` |
| `m.float.isvalid FMT X` | predicate |

**A result is written in the form of the first value**: the shortest decimal for a decimal, a
hex-float for a hex-float, and `0x` bits for bits. A chain of operations on bits or hex-floats never
pays for a decimal conversion. To convert between formats, go through the exact hex-float: `m.float.tohex
f64 X h; m.float.tobits f32 "$h" b` rounds an f64 to f32 correctly.

## Settings

| setting | default | meaning |
|---|---|---|
| `m.digits` | 16 | significant digits of `m.div`, `m.sqrt`, `m.average` and a negative `m.pow` (1 to 1000; otherwise status 2) |
| `m.maxdigits` | 10000 | the longest significand an exact result may have; past it, status 1 (it stops `m.add 1e100000 1` from building a 100001-digit string, and powers from running away) |
| `m.plain` | 20 | padding zeros printed before a result switches to scientific form |

They are read with a plain `${SHLIBS_CFG_m_digits:-16}`, so a function can scope one with `local
SHLIBS_CFG_m_digits=40`. Library code that must not depend on a user's setting sets the local
itself.

## Files

```
lib/m/
  _nat          natural numbers of any size as digit strings (m._nat)
  _dec          decimal triples: parse, format, round, add, mul, div, cmp, mod; the small-operand
                fast path (m._dec)
  add sub ...   the decimal functions, one file each
  int/          _int (integer parsing) and the m.int functions
  fix/          _fix (types, words, range; _fix.dash keeps dash's -2^63 form), _arith (__m_fix_arith),
                _bits (__m_fix_bit), _expr (the formula templates and their cache),
                _fast (__m_fix_fast1/2), _conv (limits, any-size input); the public names
  float/        _flt (formats, rounding, pack/unpack, decimal and hex-float input),
                _out (shortest, exact, hex-float output), _arith (__m_flt_arith), _conv
                (__m_flt_conv); the public names
  __aliases__   the names that have no file: the m.fix and m.float variants and the typed
                m.i8 ... m.u64 and m.f16 ... m.f64 names (Names, below)
```

For dash there is one shell variant: `lib/m/fix/_fix.dash` sources the default and overrides
`__m_fix_minword` (below). ksh93 has more, because its arithmetic is exact only below 2^53 ("ksh93:
53-bit arithmetic", below): `_nat.ksh`, `_dec.ksh`, and in fix/ `_fix.ksh`, `_arith.ksh`, `_bits.ksh`,
`_expr.ksh`, `_fast.ksh`, `toword.ksh`, `fromword.ksh`, `tohex.ksh`, and in float/ `_flt.ksh`,
`_arith.ksh`, `_out.ksh`, `cmp.ksh`. Everything else is the portable default, measured in all four shells:
515 `m` tests pass in each, including the performance tests, and dash's times stay inside the same
budgets (for example `m.fix.add i8 100 27 r` 44 us, `m.fix.add_fast u32 4294967295 1 r` 6 us,
`m.float.add f64 0x3fb999999999999a 0x3fc999999999999a r` 651 us, `m.int.powmod 4 13 497` 195 us).

## Names

**One implementation per operation; the names are a table.** Every variant of an operation is an
alias for one function with some arguments filled in: `m.fix.add_wrap` is `__m_fix_arith add wrap`,
`m.i32.add` is `__m_fix_arith add chk i32`, `m.f64.sqrt` is `__m_flt_arith sqrt f64`. An alias is
text substitution, so `m.i32.add 5 7 r` runs `__m_fix_arith add chk i32 5 7 r`: no wrapper call and
no run-time dispatch on the name. The TYPE or FMT is read with one `case` per call (about a
microsecond). Alias targets check their argument count before `shift`, because dash exits on a failed
`shift`; a short call still gives status 2 with its OUTVAR emptied.

These names have no files. They are rows of `lib/m/__aliases__`, read by the loader
(lib/shlibs/_aliases, format there):

```
T = i8 i16 i32 i64 u8 u16 u32 u64
F = f16 bf16 f32 f64
m.fix.add_wrap   m.fix._arith  __m_fix_arith add wrap
m.{T}.add        m.fix._arith  __m_fix_arith add chk {T}
m.{F}.add        m.float._arith __m_flt_arith add {F}
```

The second field is the module the function lives in, imported before the alias is made. A row
with `{T}` is one name per type.

Only what is imported is made:

| import | names made | bash 5 |
|---|---|---:|
| `shlibs.import m.i32.add` | m.i32.add (and the modules it needs) | 3 ms |
| `shlibs.import m.i32` | the 50 m.i32.* names | 28 ms |
| `shlibs.import m.fix` | the m.fix.* functions and names, no typed ones | 26 ms |
| `shlibs.import m.float` | the m.float.* functions and names, no typed ones | 19 ms |
| `shlibs.import m` | everything: 456 typed names and the other 116 | 121 ms |

`m/__init__` ends with `shlibs.aliases m` (every row), `m/fix/__init__` with `shlibs.aliases m
m.fix` and `m/float/__init__` with `shlibs.aliases m m.float`. Of the 121 ms for `m`, about 69 are
the table (39 when every name exists already) and the rest loading files. Once its module is
loaded, one more name costs about 1.6 ms.

The typed names, for each T: the m.fix arithmetic and bit operations with their `_wrap`, `_sat`
and `_fast` variants (add ... bswap, add_fast ... not_fast), and from, cast, sat, min, max, isvalid,
tohex, toword, fromword. For each F: add, sub, mul, div, sqrt, neg, abs, tobits, todec, tohex,
exact, class, cmp, isvalid. `m.fix.expr` and `m.fix.wordfix` take more than a type, so they have no
typed names.

`shlibs export` follows the table: a script that imports `m.i32.add` gets the table and the modules
that row needs, and the bundle makes the same names the script would (lib/shlibs/DESIGN.md).
test/unit/m/names.test.sh checks that every row is made by `shlibs.import m`, that its function is
loaded, and that a single import makes a single name.

## Representation and techniques

### m._nat: naturals

A natural is a digit string with no leading zero. Up to 18 digits every operation is one `$(( ))`
(10^18 - 1 < 2^63 - 1). Past that the work is done in 9-digit chunks:

- **Cutting.** Chunks are cut with fixed patterns (`${s%?????????}`, `${s#?????????}`). A chunk is
  read as `1$chunk - 10^9`, so a leading zero is never octal, and written as `${v#1}` with
  `v = x + 10^9`, so no `printf` is needed.
- **Shifts.** A shift by a power of ten is concatenation. Runs of zeros are built by doubling
  (`__m_nat_rep`, log N steps).
- **Products.** `__m_nat_mul` is schoolbook multiplication on chunks held in numbered locals
  (`eval "local __mnu_a$i=..."`). Each chunk product is one arithmetic command with the carry taken
  along the row. This replaced a version that added a shifted row string per chunk: squaring 5^537
  (for the smallest f64 subnormal) went from 1.4 s to 0.1 s.
- **Division.** `__m_nat_divmod` is Knuth's algorithm D on 9-digit chunks. The divisor is
  normalised so that its first 9 digits are at least 5*10^8. Each quotient chunk is then estimated
  from at most 18 leading digits of the remainder, and the estimate is never low and at most about
  3 too high. A divisor of up to 9 digits takes the one-pass short division.
- **Powers and roots.** Powers use squaring (10^n is concatenation). `__m_nat_isqrt` is Newton's
  method, starting from the integer root of the leading 17 or 18 digits rounded up.

### m._dec: decimals

A decimal is held as three values (sign, natural with no trailing zero, exponent), parsed once per
argument. Addition aligns the exponents by concatenation, and `m.maxdigits` is checked before
anything is built. `__m_dec_round` is the only rounding code. It rounds to a multiple of 10^Q, with
the seven modes and a sticky flag for digits a division or root left out. Places (`m.round`,
`m.quantize`), significant digits (`m.roundsig`, `m.div`, `m.sqrt`) and integers (`m.floor` ...)
are all calls to it. Division computes N + 1 or N + 2 quotient digits and passes the remainder as
the sticky flag.

### m.fix: words

Inside a call a value is a shell word: the integer itself, or for a u64 above 2^63 - 1 the negative
number with the same bits. A literal `-9223372036854775808` cannot be the stored form: zsh refuses
it and dash clamps it. bash and zsh instead store the expression `(-9223372036854775807-1)`, which
they evaluate when the word is used in arithmetic; dash stores the number that
`$(( -9223372036854775807 - 1 ))` produces, since it does not evaluate an expression held in a
variable. Every 64-bit intermediate that can be -2^63 goes through `__m_fix_minword` (directly, or
via `__m_fix_word`), so the choice is made once, in `lib/m/fix/_fix.dash`. The public forms come back
through `m.fix.toword` and `m.fix.wordfix`; all of them read back as the same bits in their own
shell. Use a word as a bare name inside arithmetic (`$(( a >> 8 ))`), not as `$(( $a >> 8 ))`:
the expansion pastes bash's and zsh's expression as text, which sh cannot evaluate, while sh's
number is clamped if pasted as a literal. Tests compare the shell's form with
`m_assert_minword_text`/`m_assert_minword_repr` and check values arithmetically (`$(( a < 0 ))`),
never with `[ "$a" -lt 0 ]`.

- **Up to 32 bits.** The exact result is computed in 64 bits and then fitted to the type (checked,
  wrapped or saturated). A u32 product can reach 2^64, so it is checked with a division first.
- **64 bits.** Overflow is detected from the signs (add, sub) or by dividing back (signed mul, with
  `-1` and MIN as special cases). An unsigned product is checked from its 32-bit halves.
- **Unsigned order and division.** Order is the sign-flipped compare `(a ^ (1 << 63)) < (b ^ (1 <<
  63))`. Division is Hacker's Delight's `divlu` step: halve, divide, double, correct once.
- **Bit operations.** popcount is the SWAR sum: three masks and one multiply, `>> 56`. A logical
  shift right is the arithmetic one masked with `(1 << (64 - n)) - 1`, and clz is a binary search.

### ksh93: 53-bit arithmetic

ksh93 does its arithmetic in long double, which on arm64 (Apple silicon) is a plain double: integers
are exact only up to 2^53, and a shift, product or sum beyond that is rounded (`(1 << 62) + 1` loses
the 1; `typeset -li` does not help). Its x86_64 long double holds 64 bits, but lib/m does not count on
it. The ksh variants keep every intermediate below 2^53, and everything else stays the default's:

- **Decimals and integers.** The fast paths that do one `$(( ))` on up to 18 digits take up to 15 in
  ksh93: `__M_D` (`_dec`: 18, `_dec.ksh`: 15) is the limit every such test uses. `_nat.ksh` works in
  6-digit chunks (a chunk times a chunk plus a carry stays below 2^53) where the default uses 9.
- **m.fix values.** Inside m.fix a value is the type's value as decimal text; 64-bit arithmetic is
  worked out exactly with m._nat (one `$(( ))` while every number has at most 15 digits) and then
  fitted to the type (checked, modulo 2^64, or saturated), and bit operations work on two 32-bit
  halves (`__m_fix_halves`, `__m_fix_unhalves`: the 10^15 and 10^6 splits in `_fix.ksh` keep those
  conversions to a few `$(( ))`). A word has the same text as in bash, except that -2^63 is the
  plain `-9223372036854775808`: ksh93 never reads a 64-bit word in arithmetic.
- **Expressions.** `m.fix.expr` and the cached templates of the bit operations and `_fast` variants
  have no exact form for 64 bits in ksh93: status 2 for i64 and u64, and the `_fast` variants send
  those to the checked operations. For 32 bits a product is split into 16-bit pieces and a left
  shift or rotation masks off the bits that leave first, so no step reaches 2^53.
- **m.float.** Every significand is below 2^53, but an f64 operation's exact result is not: the
  four cores (`__m_flt_addm`, `__m_flt_mulm`, `__m_flt_divm`, `__m_flt_sqrtm`, split out of
  `__m_flt_arith` for this) compute it with m._nat in `float/_arith.ksh`, and `__m_flt_round` in
  `float/_flt.ksh` takes a significand of any length as decimal text: it divides off all but 59 to 63
  bits (the remainder a sticky bit), rounds from the two 32-bit halves, and lets the default carry
  and check the range. f16, bf16 and f32 keep the default's arithmetic. The f64 key of `m.float.cmp`
  is a string that sorts like the value, and `2M + 1` for shortest output goes through m._nat.
- **Division by a negative number.** ksh93u+ (arm64) reports any division by a negative divisor as
  "divide by zero" (`$(( -8 / -9 ))`, also with a variable); `%` works. m.int.div and m.int.fdiv
  divide by the magnitude (`(b) < 0 ? -((a) / -(b)) : (a) / (b)`, lazy in every shell), and m.fix
  divides magnitudes and sets the sign.

A `.ksh` file that keeps part of the default copies the default's function under a `_base` name first
(`__m_fix_base`, `_fix.ksh`, as `lib/shlibs/printf.ksh` does; it also copies the body ksh93's
emulated `local` splits off), then replaces it with a function that calls the copy for the cases it
leaves alone.

### Speed for crypto: expressions, not calls

A function call costs about 6 us before it does anything, so a SHA-256 block (about 3000 word
operations) would spend about 18 ms on calls alone. lib/crypto avoids calls: a round is one
arithmetic command built from generated expression strings. m.fix fits that model rather than
competing with it. The formulas for the wrapping and bitwise operations are written once, as
templates in `lib/m/fix/_expr` (`__m_fix_template`), and used three ways:

- **`m.fix.expr` hands them out.** `m.fix.expr rotr u32 x 7 e` gives `((((x) << 25) & 4294967295) |
  (((x) & 4294967295) >> 7))`. Evaluating it costs what the hand-written formula costs (about 6 us
  for `r=$(( $e ))`, against 7.6 for the formula typed in). A literal count is folded into the
  constants; a count held in a name gives a ternary. Results compose: an expression can be an
  operand of the next. Operands may contain only letters, digits, `_`, spaces and arithmetic
  operators (no `$`, backquote, `[` or quotes), so nothing in them expands when the caller
  evaluates the result.
- **The `_fast` variants evaluate them cached.** `m.fix.add_fast` and its siblings are table names
  (Names) for `__m_fix_fast2` / `__m_fix_fast1`. The template for OP and TYPE, on the names `__mfx_a` and
  `__mfx_b`, is built on the first call and kept in `__M_FIX_E_<OP>_<TYPE>` (`__m_fix_cached`), so a
  call is one lookup, one `$(( ))` and one assignment: about 20 to 28 us, against 120 to 240 us for
  the checked functions. They follow the shlibs `_fast` convention: words in, words out, nothing
  checked.
- **The checked bit operations use the same templates.** `m.fix.and`, `or`, `xor`, `not`, `shl`,
  `shr`, `rotl` and `rotr` evaluate the cached template after checking their arguments. So the
  checked, fast and expression forms cannot disagree, and the vectors check all three:
  `m_fix_wordvectors` in `test/unit/m/_helpers.sh` runs every fix.txt line of these operations
  through `m.fix.expr` and through the `_fast` variant.

lib/crypto's own formulas are unchanged; its tables and digest words now use `m.fix.toword`,
`m.fix.wordfix` and `data.bytes.fromwords` instead of lib/math. Moving those formulas onto
`m.fix.expr` is a separate decision.

### m.float: one rounding function

Values are unpacked into a class (`n z i q`), a sign, an integer significand M and an exponent E,
with value M * 2^E. Each operation only has to produce its exact result with enough extra bits: M
below 2^62 with at least P + 2 bits, and a sticky bit for bits it dropped. `__m_flt_round` then
does all the rounding (to nearest, ties to even, subnormals, overflow to infinity):

- **add** aligns with three guard bits and jams the bits shifted out into the lowest one.
- **mul** is exact: the f64 product (106 bits) is formed from 27-bit and 26-bit halves in two words
  and cut to 58 bits with a sticky bit.
- **div** is long division, 62 - P quotient bits per step: 7 steps for f64, 1 for f32.
- **sqrt** is the bit-pair square root, with a remainder that stays below 2^(P+5).

None of these touches m._nat, which is why `m.float.add` on bits costs about a millisecond and does
not grow with the exponent.

**Decimal to binary** has a bounded cost. The decimal exponent of the leading digit decides
infinity and zero without arithmetic (`1e2000` is `inf` in microseconds, where data.float took
43 s). Otherwise t, an estimate of floor(log2 value) good to about 2, comes from the leading 18
digits and E10 * log2(10) (1741647 / 2^19). One m._nat division then gives q = floor(D * 10^E10 *
2^s), with s chosen so q has P + 1 to P + 7 bits, and its remainder is the sticky bit. A q shorter
than P + 2 bits is recomputed once. An integer of up to 18 digits skips all of this.

**Binary to shortest decimal** follows Steele and White:

- **The interval.** The value's rounding interval is [v - h, v + h] with h = 2^(E-1). At a power of
  two the lower half-gap is halved again. The ends are included when M is even.
- **The candidates.** For K significant digits the only candidates are the exact digits of v
  rounded down and up. Whether one lies in the interval is decided exactly, by comparing C*10^F
  with (2M ± 1)*2^(E-1) as naturals, with the power of two computed once per call.
- **The search.** K is found by binary search up to the digits that always suffice (17, 9, 5 and 4
  for f64, f32, f16 and bf16). When both neighbours qualify, the nearer one is taken, and the even
  one on a tie. An integer below 2^P prints directly.

## Relation to the deprecated math libraries

lib/m sources neither deprecated library and changes neither. The semantics that differ, all on purpose:

- **No fixed point.** lib/math's multiply divides both operands by 1000 first, so `math.lerp 0 1000
  0.0004` is `0` and `math.pow 1.0001 10` is `1`. m is exact: `m.pow 1.0001 10` gives all 41 digits.
- **Rounding fixed.** `data.float.round 0.005 2` gives `0.10` (the carry lost the kept zeros), and
  `1.0051 2` gives `1.10`. `m.round` gives `0.01` and `1.01`; both are unit-test regressions.
- **Status for a bad number is 2** everywhere, as GUIDE.md says (lib/math gives 1). A zero divisor
  is 1 everywhere (`math.modulo` gives 2).
- **`m.div` keeps exactly `m.digits` significant digits.** `data.float.div 9 7` keeps 17.
- **The decimal family has no negative zero.** It was kept by data.float; m.float keeps it, as
  IEEE 754 does.
- **Bounded conversion cost.** `data.float.tobits f64 1e2000` took 43 s and `frombits` of the
  smallest subnormal 2.4 s. `m.float` takes microseconds and about 0.3 s for the same two (the
  subnormal's exact value has 751 digits).
- **Portable syntax.** m uses neither `${s:0:9}` nor `10#`; data.float's dash port removed those too,
  so both libraries run unchanged in dash.

The int64 family moves without a change of meaning: `math.int64` is `m.fix.toword` (signed or
unsigned, according to the decimal), `math.int64hex HEX` is `m.fix.toword i64 0xHEX`, `math.uint64`
is `m.fix.fromword u64`, and `math.int64fix` is `m.fix.wordfix`. `data.bytes` and the SHA-384 and GCM
tables now use these m names. The one textual difference is -2^63 in sh: `math.int64` gave every
shell the expression, while `m.fix.toword` gives sh its arithmetic number; callers read the word as
a bare name in arithmetic, which is the convention m's word functions use. `math.int64dle` is
replaced by `m.fix.isvalid` for a type's range and `m.cmp` for a comparison.

## Performance

### Where the time goes

The arithmetic costs under a microsecond. A shell command costs about 3 us, and a function call or
an `eval` 5 to 15 us. So a call's cost is the number of commands it runs (measured in bash 5):

| piece | us |
|---|---:|
| an empty function call / one `eval "x=1"` | 6 / 6 |
| `is.varname r` / `shell.retvar r 5` | 11 / 16 |
| `__m_dec_parse 1.5` (one decimal through the general parser) | 33 |
| `__m_dec_add` of two parsed small decimals (align, add, trim) | 107 |
| `__m_dec_fmt` | 44 |
| `__m_fix_in` (check and read one value, before its fast path) | 40 |
| `m.fix.add i32 100 27`, written out inline | 15 |

### Fast paths

The general code reads every argument into parts, works on those, and formats the result. That's
right for any input, but most calls in scripts have short plain operands. So the common shapes are
tried first, and anything else falls through to the general code unchanged:

- **Decimals.** `__m_dec_small` turns two plain decimals (`[-]digits[.digits]`: no exponent, no
  leading zero) into integers over a common power of ten, when the integer digits plus the longer
  fraction fit 17 digits. `__m_dec_smallfmt` / `__m_dec_smallfixed` write the result back. `m.add`,
  `m.sub`, `m.cmp` and `m.mul` (when the product fits 18 digits) use them, as does `m.round` with
  PLACES 0 to 17. The helpers return their results in fixed names that the caller declares
  `local` (`__m_x __m_y __m_f`, `__m_r`, `__m_p`): dynamic scoping instead of `eval`, which saves an
  `eval` per result. The names are a contract inside lib/m only. The fast path also leaves the
  OUTVAR check to `shell.retvar`, which refuses a bad name and stores nothing, instead of checking
  it twice.
- **Fixed-width integers.** `__m_fix_arith` handles two plain literals of up to 18 characters with
  one `case` for the type and one `$(( ))`. Up to 32 bits the exact result is fitted to the type
  (`__m_fix_fit` only runs when it is out of range). For 64 bits the result needs no check, since
  both operands are below 10^18; a negative u64 result takes the general path. `__m_fix_in`, which
  every m.fix function uses, reads a plain literal of up to 18 characters the same way.
- **Unary decimals.** For X already in canonical plain form (`[-]digits[.digits]`: no leading
  zero, no trailing fractional zero, at most 19 characters), `m.abs`, `neg`, `sign` and `normalize`
  are text work, and `m.floor`, `ceil` and `trunc` are text work plus at most one `$(( ))`. The
  19-character limit and the `m.plain` check keep the answer exactly what the general formatter
  prints.
- **Sums.** `__m_dec_smallsum` adds short plain values as integers over a common power of ten
  while the sum stays within 17 digits. `m.sum` uses it, and so does `m.average` when the mean is
  exact in the same places (`2 4 6`, `1.5 2.5`). Otherwise the mean goes through the division.
- **Integers.** `m.int.div`, `fdiv`, `rem`, `mod` and `gcd` take two plain integer literals of up to
  18 characters straight to shell arithmetic, and `m.int.isqrt` takes one to `__m_nat_isqrt18`.
- **Words.** `__m_fix_in` reads 19- and 20-digit 64-bit values by comparing two 10-digit halves
  (each with a 1 in front) in arithmetic, instead of `m._nat` calls. `m.fix.toword` handles
  exactly 16 hex digits for i64 and u64 inline, and `m.fix.fromword` takes a plain word of up to 18
  characters straight through. Both check and empty the OUTVAR only on a failure.
- **Floats.** `__m_flt_bitlen` is one arithmetic command in bash and zsh (a binary search written with
  `&&`) instead of a six-step loop; dash has no comma operator, so the same binary search is six `[ ]`
  tests and `$(( ))` assignments. `__m_flt_round` calls it twice per result.

The vectors (and the larger runs listed under Tests) pass in all four shells with the fast paths
on. They cover operands on both sides of every limit.

| bash 5, us per call | first version | fast paths | fixed return names |
|---|---:|---:|---:|
| `m.add 1.5 2.25` | 275 | 138 | 108 |
| `m.mul 3.14159 2.71828` | 228 | 148 | 118 |
| `m.cmp 1.5 1.50` | 173 | 91 | 77 |
| `m.round 3.14159 2` | 252 | 151 | 120 |
| `m.fix.add i32 100 27` | 205 | 124 | 121 |
| `m.fix.add_fast u32 …` / `m.fix.rotr_fast u32 …` | | | 24 / 28 |
| `r=$(( $e ))` with `m.fix.expr rotr u32 x 7 e` | | | 6 |
| `m.float.add f64` on bits | 620 | 560 to 600 | 580 |
| `m.add 1e40 1` (general path) | 412 | 462 | 450 |

The rest of `m.add`'s 108 us is the two helper calls, `shell.retvar`, and the argument tests that
pick the path. Writing each function's arithmetic inline would get it to about 60 us, but the same
dozen lines would then appear in add, sub, mul and cmp, so that was not done.
`m.float.add` is about 200 us of input (`__m_flt_in` twice), 90 of rounding, 75 of output and the
rest the operation. Its remaining cost is spread thin.

### Compared with lib/math and lib/data/float

Same arguments, same answers, bash 5, us per call:

| call | lib/math | lib/m |
|---|---:|---:|
| add two values (`math.sum 1.5 2.25` / `m.add`) | 479 | 105 |
| `sum 1 2 3.5` | 681 | 372 |
| `average 2 4 6` | 639 | 272 |
| `round 3.14159 2` | 159 | 123 |
| `floor -2.5` | 185 | 40 |
| `abs -0.5` | 67 | 38 |
| `sign -0.5` | 179 | 36 |
| `modulo -7 3` / `m.mod` | 334 | 282 |
| `clamp 15 0 10` | 420 | 282 |
| `min 3 1 2` | 547 | 317 |
| `gcd 1071 462` / `m.int.gcd` | 85 | 49 |
| `pow 1.5 3` | 330 | 280 |
| `sqrt 99` / `m.int.isqrt` | 106 | 82 |
| `int64 18446744073709551615` / `m.fix.toword u64` | 110 | 104 |
| `int64hex ffffffffffffffff` / `m.fix.toword u64 0xffffffffffffffff` | 58 | 39 |
| `uint64 -1` / `m.fix.fromword u64` | 79 | 58 |

| call | data.float | lib/m |
|---|---:|---:|
| `add 1.5 2.25` | 1348 | 101 |
| `mul 3.14159 2.71828` | 898 | 115 |
| `div 1 3` | 12132 | 397 |
| `compare 1.5 1.50` / `m.cmp` | 1014 | 75 |
| `round 3.14159 2` | 419 | 125 |
| `add 1e40 1` | 8473 | 446 |
| `tobits 0.1 64` / `m.float.tobits f64 0.1` | 22459 | 1000 |
| `frombits 3fb999999999999a 64` / `m.float.exact` | 12427 | 1471 |
| `tobits 1e300 64` | 1233463 | 34378 |

lib/math is fast partly because of its fixed point: its results are wrong past six decimals or
about 9*10^12 (`math.lerp 0 1000 0.0004` is 0). lib/m is exact at these speeds.

### Slowest shell under `test/run.sh -v m`

All four shells run in parallel, so these figures are higher than the single-shell ones above. The
budgets in the tests are about 4 times them.

| call | us |
|---|---:|
| `m.isvalid 1.5`, `m.isint`, `m.int.isvalid`, `m.fix.min` | 45 to 60 |
| `m.add 1.5 2.25`, `m.sub`, `m.mul`, `m.round 3.14159 2` | 140 to 180 |
| `m.cmp 1.50 1.5e0` (general path), `m.div 1 8` | 250, 470 |
| `m.sqrt 2.25` | 4200 |
| `m.fix.add i8 100 27`, the other m.fix operations | 140 to 330 |
| `m.int.gcd 1071 462`, `m.int.powmod 4 13 497` | 190, 680 |
| `m.float.add f64` on bits, `mul`, `div` | 1100 to 1450 |
| `m.float.sqrt f64` on bits | 1700 |
| `m.float.tobits f64 0.1` | 1800 |
| `m.float.todec f64 0x3fb999999999999a` (0.1) | 5800 |

Measured one call at a time in bash 5:

| call | time |
|---|---:|
| `m.float.add f64 0.1 0.2` (two decimal inputs, decimal output) | 10 ms |
| `m.float.tobits f64 1e300` | 34 ms |
| `m.float.tobits f64 5e-324` | 48 ms |
| `m.float.exact f64 0x0000000000000001` | 105 ms |
| `m.float.todec` of the same | 320 ms |

## Tests

`test/unit/m` has one test file per module, each with a `test_perf`. They check examples, print
mode, every status, an emptied OUTVAR and the vectors in `test/support/m/*.txt`, plus regressions
for the lib/math and data.float bugs above. The vectors come from independent Python models:
`decimal.Decimal` and `fractions.Fraction` for decimals and integers, Python integers for m.fix,
and an exact-rational IEEE 754 rounding model for m.float. They are regenerated with `python3
test/support/m/gen_vectors.py`, and nothing in lib/ uses Python. The sh run reads the same vectors;
`m_vectors` maps the bash/zsh -2^63 text to dash's number form (and ksh93's plain text), and the
m.fix helpers check that each word still reads back as the right bits. In ksh93 the expression
vectors for i64 and u64 check status 2 instead, and the word tests do not read a 64-bit word in
arithmetic.

Before the vectors were cut down to their present size, larger runs passed in all four shells:
2468 m._nat cases, 4481 decimal, 19556 m.fix, 1500 m.int and 5126 m.float.

## Gotchas found writing it

- **zsh reads a pattern held in a variable literally.** `${s#$p}` with `p='?????'` removes nothing.
  Every cut is therefore written out, with case tables for variable lengths (`__m_nat_head`,
  `__m_nat_split`).
- **zsh reads `--300` as a decrement.** `$((-$x))` fails when `$x` is negative ("lvalue
  required"), so write `$((0 - $x))`. bash accepts both.
- **A helper that assigns through `eval "$OUT=..."` must not share a local name with its caller.**
  The recursion in an early `__m_nat_isqrt`, and an `m.div` whose locals shared the division
  kernel's prefix, both wrote their results into their own locals. Each function in lib/m has a
  prefix of its own.
- **zsh's default arithmetic precedence is not C's.** Every expression that mixes `<<`, `>>`, `&`,
  `|` or `^` with `+`, `-` or `*` is fully parenthesised.

## Not done yet

- **From the plan:** f128 and the 128-bit integers (both would take the generic m._nat path);
  `m.float.fma`; `nextup`, `nextdown`, `frexp`, `ldexp`; float `tobytes` / `frombytes` (meanwhile,
  `m.float.tobits` with `data.bytes.fromhex`).
- **Smaller pieces:** the decimal contexts `dec32` / `dec64` / `dec128`; `m.lerp`, `m.percent`,
  `m.median`; data.array input to the variadic functions.
- **Out of scope for now:** `sin`, `cos`, `log` and `exp`.
