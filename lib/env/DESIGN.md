# lib/env: what shell are we in, and random numbers

| function | status 0 when |
|---|---|
| `env.isbash` | `SHLIBS_SHELL` is `bash` |
| `env.iszsh` | `SHLIBS_SHELL` is `zsh` |
| `env.isbash3` | the shell is bash and `BASH_VERSINFO[0]` is 3 |

These are the only functions allowed to look at which shell is running, besides the per-shell file
selection in `lib/shlibs/import` and the detection in `shlibs`. Library code should not call them to
branch: put the difference in a `.bash` / `.zsh` file or behind `shlibs.compat` instead (see AGENTS.md).
There are no per-shell variants of these files: they only compare shlibs' own variables.
Tests: `test/unit/env/is*.test.sh`.

## Random numbers

| function | result |
|---|---|
| `env.rand [OUTVAR]` | a pseudo-random integer 0..32767, like `$RANDOM` |
| `env.random [[MIN] MAX] [OUTVAR]` | a uniform integer from MIN to MAX inclusive; no bounds: 0..2^30-1; MAX only: 0..MAX |

Both print the value, or assign it to OUTVAR (through `shlibs.retvar`). A trailing argument that is not an
integer is OUTVAR, so `env.random 6 r` is 0..6 into `r`. Status 2 on a bad OUTVAR name; `env.random` also
returns 2 for a bound that is not a decimal integer of at most 18 digits, MIN > MAX, MAX - MIN of 2^60 or
more, or more than three arguments. Neither is suitable for passwords, keys or tokens.

| file | used by | how |
|---|---|---|
| `rand` | default (sh) | the shell's own `$RANDOM` if reading it twice gives two values (ksh, mksh, busybox ash); otherwise a 31-bit LCG (ANSI C `rand()` constants, top 15 bits returned) in `__env_rand_state`, seeded on the first call from `$$` and `date +%s` (one process, once) |
| `rand.bash`, `rand.bash3` | bash, bash 3 | `$RANDOM`; `.bash3` sources `.bash` |
| `rand.zsh` | zsh | `$RANDOM`, reseeded once per subshell (see below) |
| `random` | every shell | portable; built on `env.rand`, which it imports itself |

`env.random` draws k = 1..4 values of 15 bits from `env.rand` (the fewest that cover MAX - MIN + 1 values),
rejects a draw at or above the largest multiple of MAX - MIN + 1 below 2^(15k), and returns
MIN + draw % (MAX - MIN + 1), so there is no modulo bias. At most half the draws are rejected; a die
(1..6) needs one draw and rejects 2 values in 32768. Bounds are normalised before arithmetic so `08` is 8,
not an octal error. 18 digits keeps MAX - MIN inside 64-bit arithmetic.

Gotchas:

- zsh does not reseed `$RANDOM` in a subshell, and reading it there does not advance the parent, so
  `$(echo $RANDOM)` gives the same number every time. `rand.zsh` reseeds on the first call in each subshell
  (`ZSH_SUBSHELL` > 0) from the inherited state xor `$sysparams[pid]` (zsh/system, loaded when the file is
  sourced), so `x=$(env.rand)` and `x=$(env.random 1 6)` vary. Without zsh/system it would repeat.
- bash reseeds `$RANDOM` in subshells itself.
- The emulated default cannot fix print mode: `$(env.rand)` advances the state only in the subshell, so
  repeated calls print the same number. Use OUTVAR (also much faster: no fork).
- `env.random` uses globals named `__env_random_*` and unsets them before returning.

Tests: `test/unit/env/rand.test.sh`, `test/unit/env/random.test.sh` (ranges, every face of a die, negative
and 4-draw ranges, leading zeros, print mode varying in a subshell, usage errors, no leaked globals).
