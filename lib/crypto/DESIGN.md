# lib/crypto: cryptographic primitives

The primitives a TLS 1.3 client needs, on byte arrays (lib/bytes), from bashcurl's `bash_crypto.sh`.
The `.bash` files are pure bash 4.3+ (namerefs, no external tools). In bash 3.2, zsh and sh the default
files run: `sha256`, `sha384` and `hmac` use `openssl dgst`, and the rest fail with status 2 and
"needs bash 4.3 or later".

| function | meaning | default file |
|---|---|---|
| `crypto.sha256 IN OUT` | SHA-256 (32 bytes) | `openssl dgst -sha256` |
| `crypto.sha384 IN OUT` | SHA-384 (48 bytes) | `openssl dgst -sha384` |
| `crypto.hmac KEY MSG OUT` | HMAC-SHA256 | `openssl dgst -mac HMAC -macopt hexkey:` |
| `crypto.hkdf SALT IKM INFO LENGTH OUT` | HKDF-SHA256 (RFC 5869) | status 2 |
| `crypto.aes KEY BLOCK OUT` | AES-128, one 16-byte block, encryption only | status 2 |
| `crypto.gcmseal KEY IV AAD PT OUT TAG` | AES-128-GCM encryption; 16-byte tag in TAG | status 2 |
| `crypto.gcmopen KEY IV AAD CT TAG OUT` | AES-128-GCM decryption; status 1 for a bad tag | status 2 |
| `crypto.x25519 SCALAR U OUT` | X25519 (RFC 7748), 32 bytes each | status 2 |

All arguments are names of byte arrays. Status 0 ok; 1 as listed, or openssl missing or failing; 2 a bad
argument count, an input that is not a byte array, or (default files) a shell without the pure-bash code.

`crypto.util` (internal, `util.bash`) holds the bash-only byte helpers the crypto, x509 and tls code
shares: `__crypto_hex2b`, `b2hex`, `b2esc`, `writeb`, `file2b`, `randhex`, `zero`, `xor`, `eq`, `emit`,
`mktemp`. Internal steps are also functions: `__crypto_hkdf_extract`, `__crypto_hkdf_expand`,
`__crypto_hkdf_label` (TLS 1.3 HKDF-Expand-Label), `__crypto_aes_expand`, `__crypto_gcm_crypt`,
`__crypto_fe_*` (field arithmetic mod 2^255-19).

## Decisions

- **Bash-only, not portable.** The pure code was written for bash's namerefs and integer arrays and runs
  hot loops (AES rounds, 16-limb field multiplication); a portable version through `array.*` would be far
  slower than its current several seconds per handshake. So it is a set of `.bash` files, and the other
  shells use openssl where a one-process call does the job.
- **Native helpers, not lib/bytes.** lib/bytes validates every array on every call, which is right for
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
- **Not constant time.** Shell arithmetic and array indexing leak timing; do not use this where an
  attacker can measure it. The tag comparison in `gcmopen` (`__crypto_eq`) does not exit early.
- **Generated, then maintained.** The `.bash` files were produced from `bash_crypto.sh` by renaming
  (its `tb_` prefix became `__crypto_`), then edited by hand; there is no generator to re-run.

Tests: `test/unit/crypto` (vectors from FIPS 180-4, RFC 4231, RFC 5869, FIPS 197, the GCM spec and
RFC 7748; `_helpers.sh` has `pure_bash`, `only_bash`, `h` and `hx`).
