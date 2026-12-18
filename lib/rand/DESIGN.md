<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/rand: pseudo-random numbers

Moved from lib/env. Not for passwords, keys or tokens.


| function | result |
|---|---|
| `rand.rand [OUTVAR]` | a pseudo-random integer 0..32767, like `$RANDOM` |
| `rand.random [[MIN] MAX] [OUTVAR]` | a uniform integer from MIN to MAX inclusive; no bounds: 0..2^30-1; MAX only: 0..MAX |

Both print the value, or assign it to OUTVAR (through `shell.retvar`). A trailing argument that is not an
integer is OUTVAR, so `rand.random 6 r` is 0..6 into `r`. Status 2 on a bad OUTVAR name; `rand.random` also
returns 2 for a bound that is not a decimal integer of at most 18 digits, MIN > MAX, MAX - MIN of 2^60 or
more, or more than three arguments. Neither is suitable for passwords, keys or tokens.

| file | used by | how |
|---|---|---|
| `rand` | default (sh) | the shell's own `$RANDOM` if reading it twice gives two values (ksh, mksh, busybox ash); otherwise a 31-bit LCG (ANSI C `rand()` constants, top 15 bits returned) in `__rand_rand_state`, seeded on the first call from `$$` and `date +%s` (one process, once) |
| `rand.bash` | every bash | `$RANDOM` |
| `rand.zsh` | zsh | `$RANDOM`, reseeded once per subshell (see below) |
| `random` | every shell | portable; built on `rand.rand`, which it imports itself. The draw is `__rand_random_pick` |
| `random.ksh` | ksh93 | the default for bounds of up to 15 digits and a span below 2^45; otherwise the span, the joined draws, the rejection limit and the result as exact decimal text (m._nat), since ksh93's arithmetic is exact only below 2^53 |

`rand.random` draws k = 1..4 values of 15 bits from `rand.rand` (the fewest that cover MAX - MIN + 1 values),
rejects a draw at or above the largest multiple of MAX - MIN + 1 below 2^(15k), and returns
MIN + draw % (MAX - MIN + 1), so there is no modulo bias. At most half the draws are rejected; a die
(1..6) needs one draw and rejects 2 values in 32768. Bounds are normalised before arithmetic so `08` is 8,
not an octal error. 18 digits keeps MAX - MIN inside 64-bit arithmetic.

Gotchas:

- zsh does not reseed `$RANDOM` in a subshell, and reading it there does not advance the parent, so
  `$(echo $RANDOM)` gives the same number every time. `rand.zsh` reseeds on the first call in each subshell
  (`ZSH_SUBSHELL` > 0) from the inherited state xor `$sysparams[pid]` (zsh/system, loaded when the file is
  sourced), so `x=$(rand.rand)` and `x=$(rand.random 1 6)` vary. Without zsh/system it would repeat.
- bash reseeds `$RANDOM` in subshells itself.
- The emulated default cannot fix print mode: `$(rand.rand)` advances the state only in the subshell, so
  repeated calls print the same number. Use OUTVAR (also much faster: no fork).
- `rand.random` uses globals named `__rand_random_*` and unsets them before returning.

Tests: `test/unit/rand/rand.test.sh`, `test/unit/rand/random.test.sh` (ranges, every face of a die, negative
and 4-draw ranges, leading zeros, print mode varying in a subshell, usage errors, no leaked globals).
The `dash` target runs `/bin/dash` against the default files; the print-mode variation case skips there,
because the emulated generator seeds each subshell identically (see above). All other cases pass.
