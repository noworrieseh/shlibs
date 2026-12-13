<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/crypto/sig: signature verification

Public-key signature checks on byte arrays (lib/data/bytes): what X.509 certificates and TLS 1.3 use.
Verification only; there is no signing (nothing here needs a private key, and shell arithmetic is not
constant-time: see lib/crypto/DESIGN.md).

| function | meaning |
|---|---|
| `crypto.sig.ecdsa QX QY SIGNATURE DIGEST` | ECDSA on P-256 (32-byte coordinates) or P-384 (48); SIGNATURE in DER (SEQUENCE of r, s); DIGEST any hash, its leftmost bytes used as FIPS 186 says |
| `crypto.sig.rsa_pkcs1 N E SIGNATURE DIGEST` | RSASSA-PKCS1-v1_5 (RFC 8017 8.2.2); DIGEST SHA-256 (32 bytes) or SHA-384 (48), which picks the DigestInfo |
| `crypto.sig.rsa_pss N E SIGNATURE DIGEST` | RSASSA-PSS (RFC 8017 8.1.2) with SHA-256, MGF1-SHA-256 and a 32-byte salt (X.509's PSS profile, TLS 1.3's rsa_pss_rsae_sha256) |

All arguments are names of byte arrays; keys big-endian (an RSA modulus may have DER's leading zero
byte). Status 0 valid; 1 invalid (also: a malformed signature, r or s out of range, a point not on the
curve, a signature not below N, a modulus outside 512 to 16384 bits); 2 for a wrong argument count, a
bad name, an empty key, coordinates that are not 32 or 48 bytes, or a DIGEST of a length the function
does not take.

```sh
shlibs.import crypto.sig.ecdsa crypto.hash.sha256.bytes data.bytes.fromhex
crypto.hash.sha256.bytes MSG DG
crypto.sig.ecdsa QX QY SIG DG && echo valid
```

The code was crypto/x509's (`__crypto_x509_ecdsa_verify*`, `rsa_verify_pkcs1_sha256`,
`rsa_verify_pss_sha256` and the arithmetic under them), moved here so that it can be used without a
certificate; x509 and lib/net/tls now call these public functions.

## Files

| file | shells | what |
|---|---|---|
| `_common.bash` | bash | the arithmetic (internal): array bignums (`bn_*`, `mont_*`, `mod_*`), the expression generator (`ff_*`), `bn_pow_public`, `rsa_public_op` |
| `_common` | sh | POSIX port of the generated-expression arithmetic (`ff_*`, `bn_*`, `bn_pow_public`, `rsa_public_op`): expressions compile to semicolon-separated `$((...))` assignments, limbs live in `data.array.*` proxies |
| `_common.ksh` | ksh93 | the default with narrower limbs (`__CRYPTO_SIG_BB` 20, `__CRYPTO_SIG_EB` 23, 12 and 18 limbs for the curves), so sums of products stay below 2^53 (lib/crypto/DESIGN.md, "ksh") |
| `ecdsa.bash` | bash | `crypto.sig.ecdsa`; the curve code (`ec_init`, `ecdsa_fast`) and the original array code (`p256_*`, `ecdsa_verify*_slow`); byte-array slicing through `data.array.slice` in the `.bash` file (zsh gets it through the porter) |
| `ecdsa` | sh | POSIX ECDSA verifier: same curve code and generated arithmetic, `data.array.*` byte arrays, public and internal names as in the other shells |
| `rsa_pkcs1.bash` | bash | `crypto.sig.rsa_pkcs1`; `__crypto_sig_rsa_key` (the modulus to limbs, size check), which rsa_pss shares; `data.array.slice`/`fill` in the `.bash` file |
| `rsa_pkcs1` | sh | POSIX PKCS#1 verifier, sharing the default `_common` and `data.array.*` byte arrays |
| `rsa_pss.bash` | bash | `crypto.sig.rsa_pss`, `__crypto_sig_mgf1_sha256`; `data.array.slice`/`fill` in the `.bash` file |
| `rsa_pss` | sh | POSIX PSS verifier, including MGF1 over the `data.array.*` byte arrays |
| `*.zsh` | zsh | each `.bash` file, rewritten for zsh as it is read (`__crypto_zport_mark` / `__crypto_zport_new`, crypto/util.zsh) |

The internal functions of the four files call each other (a module family, as `hash/_common` is for
the hashes); nothing outside lib/crypto/sig calls them, except the tests that compare the fast and the
array code.

## Arrays

Byte arrays in the bash 4.3+ (and zsh-porter) files are declared with `data.array.local` and copied
and sliced with `data.array.slice` and `data.array.fill`, as AGENTS.md requires; the input namerefs and
the caller-named locals are just array names to those functions. Native arrays remain in two places, both measured:

- the generated arithmetic (`bn_*`, `ff_*`, `ec_init`, `rsa_public_op`) needs limbs in scalars and one
  arithmetic command per field operation: the array-code check took 11 s for P-256 and 9 s for
  RSA-2048 before it, against the times below. A `data.array.*` call per limb would put a function
  call and an `eval` back in the hot loop.
- the bash 3.2 to 4.2 functions (the `if shlibs.bashbefore 4 3` block at the end of each `.bash` file)
  work on native arrays with `eval` copies and convert at the boundary
  (`crypto/util`'s `__crypto_na_in`/`out`), so they can accept a `data.bytes` proxy or a native array;
  their P-256 check is ~0.64 s here. Converting every byte access to `data.array.*` would add a call
  per element throughout the signature arithmetic.

`crypto.asn1.der_read` and the DER walkers of `crypto.x509` still use native arrays; they are outside
this change and need the same treatment (or a measured exception) in a follow-up.

## Decisions

- **Signature arithmetic is generated expressions.** The elliptic-curve and RSA arithmetic follows
  lib/crypto (see its DESIGN.md): a number is limbs in scalar variables, and a whole field
  multiplication, or a whole point doubling or addition, is one generated arithmetic expression
  (`__crypto_sig_ff_gen`, `__crypto_sig_ec_init`). Montgomery multiplication with R well above the
  modulus, so values stay unreduced between operations (the comments on the point formulas track their
  size). For the curves: 29-bit limbs (10 for P-256, 14 for P-384), the primes written as four signed
  power-of-two digits so a reduction step is four terms, u1*G + u2*Q with one shared run of doublings
  and signed digits (NAF), and the inverse mod n by exponentiation. For RSA: 26-bit limbs, and the
  expression is written for its variables directly (substituting names into a 140 KB template took
  longer than the arithmetic).
- **The original array code is the fallback.** The fast point addition has no branch for adding a point
  to itself or to its negative; those cases make Z zero, which is detected at the end
  (`__crypto_sig_ecdsa_fast` returns 2, "undecided"), and then the original array code
  (`__crypto_sig_ecdsa_verify_p256_sha256_slow` for P-256, `__crypto_sig_ecdsa_verify_slow` for P-384)
  decides. It does not happen for honest signatures, and the answer is the same either way (a test
  checks that the two agree). The fast code is also stricter in two places: r = 0 and public-key
  coordinates not below the prime are rejected outright.
- **Public functions copy their inputs first.** The internal functions use namerefs whose targets are
  the caller's names, and their own locals have short names (`n`, `e`, `sig`, `em` in the RSA code, the
  limb scalars `_ex`, `_p0` ... in the curve code); a caller's array of one of those names would be
  shadowed. Each public function copies its four arguments into `_sg_*` / `_rp_*` / `_ps_*` locals
  and passes those down. The copy is a few hundred bytes.
- **The digest decides, not a hash name.** `rsa_pkcs1` takes the DigestInfo for SHA-256 or SHA-384 from
  the digest's length (both prefixes are 19 bytes, differing in the OID's last byte and the length);
  SHA-384 is new here (x509 used only SHA-256 with PKCS#1; it now also takes sha384WithRSAEncryption
  certificates). `ecdsa` truncates any digest to the
  order's length (P-256 signed over SHA-384 is what TLS's ecdsa_secp384r1_sha384 with a P-256 key would
  be), and uses a shorter one whole. `rsa_pss` takes only SHA-256: other PSS profiles need another MGF1
  hash and salt length, and nothing here uses them.
- **RSA moduli of 512 to 16384 bits.** Below 512 bits a key is no protection, and the expression
  generator's limb columns are sized for at most about 1000 limbs of 26 bits. The x509 code had no
  check.
- **Removed while moving**: `p256_scalar_mul`, `mod_exp_mont`, `mod_inverse_exp` and `sha256_bytes`,
  which nothing called, and the unused copy of `__CRYPTO_X509_P256_B` (never set) in `p256_double`.
- **Portable default**: the same code with `eval` copies instead of namerefs, on native arrays; each
  public function reads its arguments with `__crypto_na_in` (crypto/util), so a `data.array.*` proxy
  from data.bytes is accepted as well as a native array. A generated expression is kept as a
  scalar: copying it in and out as an array would lose commas and `#` substitutions; the EC tables are
  scalars named by `__crypto_sig_ec_set` / `ec_get` rather than an associative array. The defaults
  are POSIX (`dash`) ports that work on `data.array.*` proxies throughout: dash has no comma
  arithmetic, so `__crypto_sig_sh_compile` turns the generated expressions into semicolon-separated
  assignments run by `eval`, and `#` placeholders are replaced by limb indices before compiling.
  The sh ECDSA curve setup expands the fixed hex order string directly with `case` and `${x#?}`:
  no `$(data.array.join ...)` subshell and no `data.array.get` call per byte. A 100-iteration dash
  micro-benchmark put that step at ~0.34 ms (P-256) / ~0.50 ms (P-384), against ~2.0 / ~2.8 ms for
  `data.array.join` and ~2.0 / ~3.0 ms for the `get` loop.

## Performance

| (Apple silicon, `test/run.sh -v`) | bash 5.3 | zsh 5.9 | bash 3.2 | sh |
|---|---|---|---|---|
| `crypto.sig.ecdsa`, P-256 | 0.45 s | 0.58 s | 0.63 s | 0.84 s |
| `crypto.sig.rsa_pkcs1`, RSA-2048 | 0.28 s | 0.31 s | 0.45 s | 2.25 s |
| `crypto.sig.rsa_pss`, RSA-2048 | 0.34 s | 0.32 s | 0.56 s | 2.42 s |

The RSA checks are about five times slower in real dash than in bash 3.2: every generated limb
assignment is `eval`'d and there are no native arrays. The unit tests give sh its own budgets for
that reason. The two slow ECDSA wrappers in the sh `ecdsa` delegate to the fast verifier rather than
supplying an independent array fallback (dash has no native arrays); the test vectors never exercise
the exceptional path where the fast code returns status 2.

Before the generated expressions: ECDSA P-256 11 s, P-384 32 s, RSA-2048 9 s. About half of an RSA
check is generating the expression for its modulus, once per call. P-384 costs about 2.5 times P-256.

Tests: `test/unit/crypto/sig` on `test/support/sig_vectors.txt` (37 vectors from Python
`cryptography`: P-256 and P-384 with SHA-256 and SHA-384, RSA-2048 and RSA-3072, PKCS#1 with both
hashes and PSS; valid ones, and invalid ones for every field), the fast/array agreement, and argument
checks; in all four test shells.
