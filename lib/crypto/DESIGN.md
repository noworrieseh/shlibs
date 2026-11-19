# lib/crypto: cryptographic primitives

The primitives a TLS 1.3 client needs, on byte arrays (lib/data/bytes), from bashcurl's `bash_crypto.sh`.
The `.bash` files are pure bash 4.3+ (namerefs, no external tools), and the `.zsh` files pure zsh (see
"zsh" below; `crypto.asn1`, `crypto.sig` and `crypto.x509` in zsh are their `.bash` files adapted as
they are read, by the porter in util.zsh). In bash 3.2
and sh the default files run: every `crypto` function is a full portable pure-shell port, using `eval`
copies and native arrays where the `.bash` files use namerefs. No function in this library shells out
to openssl.

`crypto` is split by what the primitive does: `hash` (SHA-2, HMAC, HKDF), `aead` (AES-GCM), `cipher`
(AES block), `kx` (X25519), `sig` (ECDSA and RSA signature checks), `asn1` (DER reading) and `x509`
(certificates). Import a whole group (`shlibs.import crypto.hash`) or one function (`shlibs.import
crypto.aead.gcmseal`).

| function | meaning | default file |
|---|---|---|
| `crypto.hash.sha256 IN OUT` | SHA-256 (32 bytes) | `hash/sha256`: portable pure shell |
| `crypto.hash.sha384 IN OUT` | SHA-384 (48 bytes) | `hash/sha384`: portable pure shell |
| `crypto.hash.hmac KEY MSG OUT` | HMAC-SHA256 | `hash/hmac`: portable pure shell |
| `crypto.hash.hkdf SALT IKM INFO LENGTH OUT` | HKDF-SHA256 (RFC 5869) | `hash/hkdf`: portable pure shell |
| `crypto.hash.md_pad ARRAY BLOCK LENBYTES` | append Merkle-Damgard padding (BLOCK 64/128, LENBYTES 8/16) | `hash/md_pad`: portable pure shell |
| `crypto.cipher.aes KEY BLOCK OUT` | AES-128, one 16-byte block, encryption only | `cipher/aes`: portable pure shell |
| `crypto.aead.gcmseal KEY IV AAD PT OUT TAG` | AES-128-GCM encryption; 16-byte tag in TAG | `aead/gcmseal`: portable pure shell |
| `crypto.aead.gcmopen KEY IV AAD CT TAG OUT` | AES-128-GCM decryption; status 1 for a bad tag | `aead/gcmopen`: portable pure shell |
| `crypto.kx.x25519 SCALAR U OUT` | X25519 (RFC 7748), 32 bytes each | `kx/x25519`: portable pure shell |
| `crypto.sig.ecdsa QX QY SIG DIGEST` | ECDSA P-256 / P-384 check; status 1 for an invalid signature | `sig/ecdsa`: portable pure shell |
| `crypto.sig.rsa_pkcs1 N E SIG DIGEST` | RSA PKCS#1 v1.5 check, SHA-256 or SHA-384 digest | `sig/rsa_pkcs1`: portable pure shell |
| `crypto.sig.rsa_pss N E SIG DIGEST` | RSA-PSS check (SHA-256, MGF1-SHA-256, 32-byte salt) | `sig/rsa_pss`: portable pure shell |
| `crypto.asn1.der_read ARRAY POS TAG OFF LEN NEXT` | one DER element: tag, contents offset and length, next offset | `asn1/der_read`: portable pure shell |
| `crypto.asn1.oid_text ARRAY OFF LEN OUT` | a DER OBJECT IDENTIFIER in dotted form | `asn1/oid_text`: portable pure shell |
| `crypto.x509.verify HOST CABUNDLE CHAINFILE` | certificate chain and hostname check; reason in `X509_ERROR` | one file for all shells, on `x509/_common` |
| `crypto.x509.verify_chain HOST CABUNDLE CHAIN [LEAFMAP]` | the same for an array of hex DER certificates | one file, on `x509/_common` |
| `crypto.x509.parse DER MAP` | a certificate's fields into a data.map | one file, on `x509/_common` |
| `crypto.x509.pem_read FILE ARRAY` | the certificates of a PEM file, as hex DER | one file, on `x509/_common` |
| `crypto.x509.hostmatch MAP HOST` | HOST against a parsed certificate's subjectAltName | one file, on `x509/_common` |

The arguments are names of byte arrays, except where a map, a file, a host or a number is listed.
Status 0 ok; 1 as listed; 2 a bad argument count or an input that is not a byte array. The groups
with more to say have their own design docs: `sig/DESIGN.md`, `asn1/DESIGN.md`, `x509/DESIGN.md`.

`crypto.util` (internal) is `__crypto_zchunk` and the porter of the `.bash` files
(`__crypto_zport_mark`, `__crypto_zport_new`, `__crypto_zport`, `__crypto_zeval`) in `util.zsh`
(below); there is no `util.bash`, and the default `util` has the native/proxy array bridge of the
portable sig and x509 defaults (`__crypto_na_in`, `na_out`, `na_sync`, `na_fromhex`, `na_tohex`,
`na_eq`), which nothing in bash 4.3+ calls. The byte helpers the crypto, x509 and tls code shared are the general data.bytes
functions, whose bash and zsh files use the same techniques: `fromhex`, `tohex`, `write`, `read`,
`random`, `fromstr` and `eq_fast` (the unchecked `eq`; was `__crypto_hex2b`, `b2hex`, `writeb`, `file2b`, `randhex`,
`tobytes` and `eq`); `zero` is `data.array.repeat NAME N 0`; `xor`, `emit` and `mktemp` had no
callers left. The signature checks that compare arrays of limbs (above 255, so not bytes) use
`__crypto_sig_limbs_eq`, one string comparison. Internal steps are also functions, prefixed by their group:
`__crypto_hash_hkdf_extract`, `__crypto_hash_hkdf_expand`, `__crypto_hash_hkdf_label` (TLS 1.3
HKDF-Expand-Label), `__crypto_hash_copy_in` in hash/_common (the portable hash defaults' input bridge),
`__crypto_cipher_aes_expandw` (key schedule as 44 words), and
`__crypto_aead_gcm_crypt` and `__crypto_aead_gcm_decrypt` (both through `__crypto_aead_gcm_core`).

## Decisions

- **Arrays**. AGENTS.md requires `data.array.*` in `lib`, with measured exceptions recorded in a
  library's DESIGN.md.   `hash/hkdf`'s bash and zsh files now use `data.array.local`, `fill`, `push`, `slice` and
  `length` for their block and label arrays (measured here: 19.1 ms to 20.1 ms per call in bash 5,
  9.2 ms to 9.4 ms in zsh; the portable default already used `data.array.*` for its output), and
  `hash/sha384.bash` declares its working arrays with `data.array.local`. The
  hot primitives keep native arrays in their per-shell files: SHA message schedules and state,
  AES/GHASH tables, X25519 limbs, and the bignum/Montgomery code, where a call per element would
  dominate the arithmetic (see the timings in this file, sig/DESIGN.md, asn1/DESIGN.md and
  x509/DESIGN.md). The x509 DER walk and the asn1 readers have their own measured exceptions; the
  portable defaults bridge proxies and native arrays through `crypto/util`.
- **The fast files are bash-only, but the defaults are no longer stubs.** The pure code was written for
  bash's namerefs and integer arrays and runs hot loops (AES rounds, field multiplication) as single
  large arithmetic expressions. The `.bash` files keep that form; the defaults for bash 3.2 and sh
  keep the same expressions but copy nameref arguments in and out with `eval` and work on native arrays.
  Where `data.bytes.*` writes its `NAME__a_N` representation, the crypto defaults convert at the
  boundary. `hash/_common` holds the two copy helpers the hash defaults share; it accepts either the
  proxy form or a native array on input and writes both on output, so callers can use either. The
   portable defaults cost about 2.1 ms for SHA-256, 3.0 ms for SHA-384 and 8 ms for HMAC-SHA256 in sh
   (bash 3.2 POSIX mode, Apple silicon), against 1.2 ms, 1.8 ms and 4.7 ms in the pure-bash files.
- **Merkle-Damgard padding is shared.** SHA-256 and SHA-384 used six copies of the same 0x80/zeros/
  bit-length rule. `crypto.hash.md_pad ARRAY BLOCK LENBYTES` is the public form, and all six SHA files
  call it on their native message array; there is no proxy/native bridge in this module. For a 3-byte
   message it costs about 0.2 ms (bash), 0.06 ms (zsh), 0.7 ms (bash 3.2) and 0.7 ms (sh), including
   the test's array reset.
- **Digest serialization is shared too.** The six SHA files used their own big-endian loops to turn
  `_H` into the digest. They now call `data.bytes.fromwords 4|8 OUT be ...` straight into the caller's
  array; it validates each word with `math.int64` and writes the byte array once, so a failed call leaves
  OUT alone and the old output bridge is gone. X25519's four little-endian words use the same function
  with `le`. GCM's per-block bytes are still appended inline: a function call for every 16-byte block
  would cost more than the block's own arithmetic, and AES's round-key bytes are read as scalars in the
  cipher's hot loop.
- **data.bytes, with unchecked forms for hot paths.** The byte helpers were once bashcurl's own, in
  util.bash, because `data.bytes` validated every array byte by byte. Its bash and zsh files now check
  a whole array in one or two expansions, so the crypto, x509 and tls code uses `data.bytes`, and
  `data.bytes.eq_fast` (no check) where it compares arrays it has made itself. The public functions
  still check their argument counts.
- **sha384 uses 64-bit words.** bash arithmetic is 64-bit, so `sha384.bash` keeps each SHA-512 word in
  one integer: additions wrap mod 2^64, and because `>>` is an arithmetic shift every right shift is
  masked. Each round is a single arithmetic command (the round and message-schedule expressions are
  built once at load, with the masks expanded to literals) with no function calls, and the round
  constants are an integer array. That is about 15 times faster than the first version (pairs of 32-bit
  halves, a function call per rotation and addition): roughly 2 ms per block, faster than the old
  openssl default's process and temporary file.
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
- **hex in 64-bit steps.** `data.bytes.fromhex` (`fromhex.bash`, `fromhex.zsh`; this was
  `__crypto_hex2b`) converts sixteen digits per step after cutting the text into 256-digit pieces
  (substrings far into a long string are slow: 4 KB went from 200 ms to 13 ms). `data.bytes.tohex` and
  `write` format the whole array with one `printf`; see lib/data/bytes/DESIGN.md for what their check
  of the array costs.
- **hmac/hkdf** are four and eight SHA-256 blocks and little else; only the pad construction was
  tightened.
- **Not constant time.** Shell arithmetic and array indexing leak timing; do not use this where an
  attacker can measure it. The tag comparison in `gcmopen` (`data.bytes.eq_fast`) does not exit early.
- **Generated, then maintained.** The `.bash` files were produced from `bash_crypto.sh` by renaming
  (its `tb_` prefix became `__crypto_`), then edited by hand; there is no generator to re-run. The files
  were later grouped under `hash`, `aead`, `cipher`, `kx` and `x509`, and their internal names given the
  same prefixes; `sig` and `asn1` were split out of `x509` later still (see x509/DESIGN.md).

## zsh

zsh 5.9 has no namerefs, so the `.bash` files cannot run there as they are; but most of what makes them
fast is plain arithmetic in text, which zsh evaluates the same way. So each `.zsh` file sources its
`.bash` file for the shared parts (tables, constants, the generators of the big expressions, and the
functions that only pass names on) and writes again only the functions that read or build arrays.

| file | shared from the `.bash` file | written for zsh |
|---|---|---|
| `util.zsh` | nothing | `__crypto_zchunk` (below); the porter used by `asn1`, `sig` and `x509` (above) |
| `hash/md_pad.zsh` | nothing | the padding function: zero bytes in one `${(l:N::0:)}` expansion |
| `hash/sha256.zsh`, `hash/sha384.zsh` | the round constants, the padding helper | the whole hash: one generated expression per block (below) |
| `hash/hmac.zsh`, `hash/hkdf.zsh` | the zero block; `__crypto_hash_hkdf` | `hmac`, `hmac256`; `hkdf_extract`, `hkdf_expand`, `hkdf_label` |
| `cipher/aes.zsh` | S-box text, round constants, `xtime`, the encryption generator (`ttable_init`, run under zsh's options) | `aes_init`, `expandw`, `expand` (the word schedule as bytes), `block`, `aes`; `block1` (unused) is removed |
| `aead/gcmseal.zsh`, `aead/gcmopen.zsh` | the reduction table, the GHASH generator (`gcm_init`, run under zsh's options), `gcm_crypt`, `gcm_decrypt`, `gcmseal`; all of gcmopen.bash | `gcm_core` |
| `kx/x25519.zsh` | the field-arithmetic generator (`x25519_init`, `x25519_op`, run under zsh's options) | `x25519` |

How they differ from bash, and why:

- **Arrays by name**: an input is copied with `"${(@P)NAME}"` and a result assigned with `set -A NAME
  ...` (a byte array never has an element starting with `-`, which `set -A` would take as an option).
  A function that takes caller-supplied names keeps the bash rule: its locals start with `_`, and a
  caller's array must not have one of those names.
- **Options**: every function sets `localoptions`, then `ksh_arrays` (the tables and generated
  expressions index from 0) and `c_precedences` (they rely on C's operator precedence; zsh's own puts
  `<<` `>>` `&` `^` `|` above `*` and `+`, so `i * 7 & 255` means `i * (7 & 255)`). The input is copied
  before `ksh_arrays` is set, because under it `${(P)NAME}` is only the first element; the helpers in
  util.zsh set `noksharrays` themselves, so they work whatever the caller has set.
- **`local -i`**: working values are integer variables, which zsh keeps as integers instead of
  converting each value to text and back (worth ~7% on its own in sha256).
- **Three zsh arithmetic limits**, found while porting; each has a workaround that the files apply:
  1. *An expression variable that is not the last operand of a comma is evaluated late.* In
     `((SCHED, ROUND))` zsh evaluates the bare `SCHED` only after `ROUND`. Writing `0+NAME` evaluates
     it in place. (`((NAME))` alone and a last operand are fine.)
  2. *About 100 operands per comma list.* One arithmetic expression with more fails with "stack
     overflow", but an expression variable evaluated inside another gets fresh room.
     `__crypto_zchunk EXPR PREFIX` cuts a long generated expression at its commas into pieces of 64
     operands (globals `PREFIX_1` ...) and returns `0+PREFIX_1,...,PREFIX_n` in `REPLY`. Used for the
     x25519 ladder step (632 operands) and inversion chain, the GHASH table and multiplication, and the
     SHA blocks.
  3. *An array element holding -2^63 cannot be read back.* zsh writes it as the text
     `-9223372036854775808` and then refuses to read that ("number truncated"), as it refuses any
     literal above 2^63 (bash wraps both). A SHA-384 message word of `0x80 << 56` is exactly that,
     so 64-bit values live in integer scalars, not arrays: the SHA state and message words, and the
     GHASH table, which is built in scalars and copied into the arrays the multiplication indexes with
     a -2^63 entry stored as the expression `(-9223372036854775807-1)` by `math.int64fix` (one key in
     about 2^60). 64-bit constants are converted once with `math.int64hex` (`hash/sha384.bash`: the
     round constants and the initial value, built with `data.array.map` and shared with `sha384.zsh`).
- **SHA-256 and SHA-384: one expression per block.** With the words in scalars a round cannot index
  them, so the compression of a block (loading the sixteen words, all rounds with the schedule in a
  circular buffer of 16, adding into `_H0`..`_H7`) is generated once, as one expression
  (`__CRYPTO_HASH_SHA256_BLOCK`, `__CRYPTO_HASH_SHA384_BLOCK`, cut by `__crypto_zchunk`). Each round
  renames a..h instead of moving them and the constants are literals. For sha256 this is ~1.6 times
  faster than running sha256.bash's per-round expressions in zsh (4 KB: 24 ms against 39 ms).
- **zsh tools**: `data.bytes.read` reads the file in one go with `zsh/mapfile` (`cat` if the module is
  missing) and `data.bytes.random` with `sysread` from `zsh/system`; both turn the text into bytes with
   `data.bytes.fromstr`'s one printf over all its characters (`"'"${^chars}`), NUL bytes included;
   padding (now `crypto.hash.md_pad`) is one `${(l:N::0:)}` expansion split into digits; the x25519
   inversion runs each step with `repeat`.

Measured on Apple silicon (zsh 5.9, bash 5.3), per call:

| | zsh | bash |
|---|---|---|
| sha256, 3 bytes / 4 KB | 1.2 ms / 25 ms | 2.4 ms / 65 ms |
| sha384, 3 bytes / 4 KB | 1.9 ms / 22 ms | 2.8 ms / 47 ms |
| hmac (sha256) | 3.3 ms | 6.7 ms |
| hkdf, 42 bytes | 6.6 ms | 13.7 ms |
| data.bytes.fromwords, 8 words | 0.7 ms | 0.9 ms |
| aes (key schedule + one block) | 0.36 ms | 0.40 ms |
| gcmseal, one block / 4 KB | 1.0 ms / 77 ms | 1.2 ms / 93 ms |
| x25519 | 72 ms | 127 ms |
| data.bytes.fromhex, 4 KB | 6.5 ms | 10.5 ms |

Before this, zsh ran the defaults: an `openssl` process and a temporary file per hash (several ms), and
status 2 for the rest.

`crypto.asn1`, `crypto.sig` and `crypto.x509` are too large to write twice: each `.zsh` file sources its
`.bash` file and rewrites the functions it defined, with the porter in `util.zsh` (namerefs to copies
written back, the same three arithmetic limits, and the syntax zsh does not share; the rules are listed
at `__crypto_zport_mark` there). It was x509's own (`x509/verify.zsh`) until the signature and DER code
moved out; a function is rewritten once, so a module whose `.bash` file imports another of the family
is safe. lib/net/tls has a zsh session too (lib/net/tls/DESIGN.md).

Tests: `test/unit/crypto/{hash,aead,cipher,kx,sig,asn1,x509}` (vectors from FIPS 180-4, RFC 4231, RFC 5869,
FIPS 197, the GCM spec and RFC 7748; the signature vectors in `test/support/sig_vectors.txt`;
`test/unit/crypto/_helpers.sh` has `pure_crypto`, `only_pure`, `h`, `hx` and `xh` (a native array as
well, for the internal functions of the portable defaults); x509 tests use `test/support/certs.sh`).
The zsh files were also checked
against the bash ones on 374 random inputs (every SHA length from 0 to 140 and around the block
boundaries, HMAC keys around 64 bytes, HKDF lengths, GCM AAD and data lengths around 16, tampered
tags, X25519 points), byte for byte, and under `set -e` and a caller's `ksh_arrays`.
