# lib/crypto: cryptographic primitives

The primitives a TLS 1.3 client needs, on byte arrays (lib/data/bytes), from bashcurl's `bash_crypto.sh`.
The `.bash` files are pure bash 4.3+ (namerefs, no external tools). In bash 3.2, zsh and sh the default
files run: `crypto.hash.sha256`, `crypto.hash.sha384` and `crypto.hash.hmac` use `openssl dgst`, and the
rest fail with status 2 and "needs bash 4.3 or later".

`crypto` is split by what the primitive does: `hash` (SHA-2, HMAC, HKDF), `aead` (AES-GCM), `cipher`
(AES block), `kx` (X25519) and `x509` (certificate chains). Import a whole group (`shlibs.import
crypto.hash`) or one function (`shlibs.import crypto.aead.gcmseal`).

| function | meaning | default file |
|---|---|---|
| `crypto.hash.sha256 IN OUT` | SHA-256 (32 bytes) | `hash/sha256`: `openssl dgst -sha256` |
| `crypto.hash.sha384 IN OUT` | SHA-384 (48 bytes) | `hash/sha384`: `openssl dgst -sha384` |
| `crypto.hash.hmac KEY MSG OUT` | HMAC-SHA256 | `hash/hmac`: `openssl dgst -mac HMAC -macopt hexkey:` |
| `crypto.hash.hkdf SALT IKM INFO LENGTH OUT` | HKDF-SHA256 (RFC 5869) | `hash/hkdf`: status 2 |
| `crypto.cipher.aes KEY BLOCK OUT` | AES-128, one 16-byte block, encryption only | `cipher/aes`: status 2 |
| `crypto.aead.gcmseal KEY IV AAD PT OUT TAG` | AES-128-GCM encryption; 16-byte tag in TAG | `aead/gcmseal`: status 2 |
| `crypto.aead.gcmopen KEY IV AAD CT TAG OUT` | AES-128-GCM decryption; status 1 for a bad tag | `aead/gcmopen`: status 2 |
| `crypto.kx.x25519 SCALAR U OUT` | X25519 (RFC 7748), 32 bytes each | `kx/x25519`: status 2 |
| `crypto.x509.verify HOST CABUNDLE CHAINFILE` | certificate chain and hostname check; reason in `X509_ERROR` | `x509/verify`: status 2 |

All arguments are names of byte arrays. Status 0 ok; 1 as listed, or openssl missing or failing; 2 a bad
argument count, an input that is not a byte array, or (default files) a shell without the pure-bash code.
`crypto.x509.verify` is described in `x509/DESIGN.md`.

`crypto.util` (internal, `lib/crypto/util` and `util.bash`) holds the bash-only byte helpers the crypto,
x509 and tls code shares: `__crypto_hex2b`, `b2hex`, `b2esc`, `writeb`, `file2b`, `randhex`, `zero`,
`xor`, `eq`, `emit`, `mktemp`. Internal steps are also functions, prefixed by their group:
`__crypto_hash_hkdf_extract`, `__crypto_hash_hkdf_expand`, `__crypto_hash_hkdf_label` (TLS 1.3
HKDF-Expand-Label), `__crypto_cipher_aes_expandw` (key schedule as 44 words), and
`__crypto_aead_gcm_crypt` and `__crypto_aead_gcm_decrypt` (both through `__crypto_aead_gcm_core`).

## Decisions

- **Bash-only, not portable.** The pure code was written for bash's namerefs and integer arrays and runs
  hot loops (AES rounds, field multiplication) as single large arithmetic expressions; a portable version
  through `data.array.*` would be many times slower. So it is a set of `.bash` files, and the other
  shells use openssl where a one-process call does the job.
- **Native helpers, not data.bytes.** `data.bytes` validates every array on every call, which is right for
  public use and too slow for inner loops, so util.bash keeps bashcurl's own helpers. The public
  functions still check their argument counts.
- **sha384 uses 64-bit words.** bash arithmetic is 64-bit, so `sha384.bash` keeps each SHA-512 word in
  one integer: additions wrap mod 2^64, and because `>>` is an arithmetic shift every right shift is
  masked. Each round is a single arithmetic command (the round and message-schedule expressions are
  built once at load, with the masks expanded to literals) with no function calls, and the round
  constants are an integer array. That is about 15 times faster than the first version (pairs of 32-bit
  halves, a function call per rotation and addition): roughly 2 ms per block, faster than the openssl
  default's process and temporary file.
- **sha256 uses the same one-command round.** `sha256.bash` keeps its words masked to 32 bits and rotates
  by doubling the word (`X = x | x<<32`, then `rotr(x,n)` is the low 32 bits of `X>>n`), so a sigma's
  three rotations share one mask. About 2.5 times faster than the first version (which was already
  inline, but used a dozen commands per round); hmac and hkdf gain with it. Unrolling eight rounds per
  command to drop the register moves was measured at only ~12% more, so it was not done.
- **Hot paths are generated arithmetic expressions.** The cost of bash code is the number of commands
  and function calls, not the amount of arithmetic inside one `((...))`. So each hot path is one long
  comma expression kept in a variable and evaluated inline (`((__CRYPTO_CIPHER_AES_ENC))`): an
  expression that names a variable holding an expression evaluates it in place, with no function call.
  The expressions are generated from short templates on first use
  (`__crypto_cipher_aes_ttable_init`, `__crypto_aead_gcm_init`, `__crypto_kx_x25519_init`; about 14 ms
  once for x25519) rather than written out, which keeps the files readable. They read and write the
  caller's local variables by fixed names (`_ae_x0`, `_gc_zh`, `_p0` ...): that is passing data through
  names, accepted here, inside one module family, because it is what removes the function calls. Every
  such expression ends in `,1` so that its status is 0 under `set -e`.
- **aes: one expression per block.** State as four 32-bit words, T-tables, all ten rounds unrolled with
  literal round-key indices (`__CRYPTO_CIPHER_AES_ENC`, working on `_ae_x0.._ae_x3` and the word array
  `_ae_k`). `__crypto_cipher_aes_expand`/`__crypto_cipher_aes_block` keep their byte-array round-key
  interface; `__crypto_cipher_aes_block1` is the earlier byte-at-a-time version, unused.
- **gcm: 64-bit GHASH with a 4-bit table.** A GHASH value is two 64-bit integers; multiplying by H uses
  Shoup's 4-bit table (16 multiples of H per key, built in one command; 32 table steps per block, in one
  expression) instead of 128 bit steps over byte arrays. Counter mode evaluates `__CRYPTO_CIPHER_AES_ENC`
  inline, so a block is two commands. About 30 times faster: roughly 0.5 ms per block plus 1.5 ms per
  call. An 8-bit table would halve the steps but costs 256 entries per key, too much for the short
  records of a handshake.
- **x25519: ten limbs of 25.5 bits, one command per ladder step.** Ten alternating 26/25-bit limbs is
  the fewest whose products fit signed 64-bit arithmetic (100 limb products per multiplication, against
  256 with sixteen 16-bit limbs), each limb a scalar variable. A ladder step (18 field operations) is one
  generated expression; two copies with the points' roles exchanged replace the conditional swap; the
  inversion is the standard 254-squaring addition chain. About 40 times faster (6 s to 0.15 s). The
  bounds that keep it from overflowing are in the comment at the top of `kx/x25519.bash`.
- **util: hex in 64-bit steps.** `__crypto_hex2b` converts sixteen digits per step after cutting the
  text into 256-digit pieces (substrings far into a long string are slow, and the old loop also
  re-measured the string on every byte: 4 KB went from 200 ms to 13 ms). `__crypto_b2hex`/`b2esc`
  format the whole array with one `printf`, and fall back to byte-at-a-time masking only if an element
  is outside 0-255. `xor`, `eq`, `zero` were measured and left alone (no gain from restructuring).
- **hmac/hkdf** are four and eight SHA-256 blocks and little else; only the pad construction was
  tightened.
- **Not constant time.** Shell arithmetic and array indexing leak timing; do not use this where an
  attacker can measure it. The tag comparison in `gcmopen` (`__crypto_eq`) does not exit early.
- **Generated, then maintained.** The `.bash` files were produced from `bash_crypto.sh` by renaming
  (its `tb_` prefix became `__crypto_`), then edited by hand; there is no generator to re-run. The files
  were later grouped under `hash`, `aead`, `cipher`, `kx` and `x509`, and their internal names given the
  same prefixes.

Tests: `test/unit/crypto/{hash,aead,cipher,kx,x509}` (vectors from FIPS 180-4, RFC 4231, RFC 5869,
FIPS 197, the GCM spec and RFC 7748; `test/unit/crypto/_helpers.sh` has `pure_bash`, `only_bash`, `h`
and `hx`; x509 tests use `test/support/certs.sh`).
