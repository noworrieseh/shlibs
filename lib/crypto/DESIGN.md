# lib/crypto: cryptographic primitives

The primitives a TLS 1.3 client needs, on byte arrays (lib/data/bytes), from bashcurl's `bash_crypto.sh`.
The `.bash` files are pure bash 4.3+ (namerefs, no external tools), and the `.zsh` files pure zsh (see
"zsh" below; `crypto.asn1`, `crypto.sig` and `crypto.x509` in zsh are their `.bash` files adapted as
they are read, by the porter in util.zsh). In bash 3.2 the extensionless defaults run: full portable
pure-shell ports using `eval` copies and native arrays where the `.bash` files use namerefs. Under sh
(`SHLIBS_SHELL_INT=sh`) the compute-heavy modules have `.sh` variants using `data.array.*` proxies and
generated arithmetic compiled to semicolon-separated assignments run by `eval`; modules whose default
is already POSIX use that default. No function in this library shells out to openssl.

`crypto` is split by what the primitive does: `hash` (MD5, SHA-1, SHA-2, HMAC, HKDF), `aead` (AES-GCM), `cipher`
(AES block), `kx` (X25519), `sig` (ECDSA and RSA signature checks), `asn1` (DER reading) and `x509`
(certificates). Import a whole group (`shlibs.import crypto.hash`) or one function (`shlibs.import
crypto.aead.gcmseal`).

| function | meaning | default file |
|---|---|---|
| `crypto.hash.sha256.bytes IN OUT` | SHA-256 (32 bytes) | `hash/sha256/bytes`: one portable file, `init`, `update` with all of IN, `final` (IO.md 6.3: one block routine, one padding path; against the separate one-shot it replaced: 3 bytes 2.6 ms against 2.3 in bash 5.3, 1.3 against 1.5 in zsh, 6.7 against 6.3 in dash; 4 KB in dash 295 ms against 773) |
| `crypto.hash.sha256.init STATE`, `.update STATE CHUNK`, `.final STATE OUT` | SHA-256 a piece at a time (IO.md section 6): STATE is one variable of text (`H0..H7 TOTAL CARRY...`, decimal), so it works in dash, holds no global, and a copy forks the hash; `update` takes any number of bytes and keeps up to 63 for the next call; `final` spends the state. `fs.file.sha256` and `io.each` use them | the package `hash/sha256`: `init` (every shell); `update` and `final` (default for bash 3.2 and later, `.zsh`, `.sh`); internal `_blocks` (the round constants and `__crypto_hash_sha256_blocks` in bash, one generated expression per block in `_blocks.zsh` and `_blocks.sh`) and `_state` (the state checks), each with the same three files |
| `crypto.hash.sha384.bytes IN OUT` | SHA-384 (48 bytes) | `hash/sha384/bytes`: portable pure shell; `.bash`, `.zsh`; `bytes.sh`: POSIX sh, eval'd assignments |
| `crypto.hash.md5.bytes IN OUT` | MD5 (16 bytes, RFC 1321; for old formats and checksums only — broken as a cryptographic hash) | `hash/md5/bytes`: one portable file, `init`, `update` with all of IN, `final` |
| `crypto.hash.md5.init STATE`, `.update STATE CHUNK`, `.final STATE OUT` | MD5 a piece at a time: STATE is one variable of text (`A B C D TOTAL CARRY...`, decimal, five to 68 words), the up to 63 unused bytes wait for the next call, and `final` spends it; a copy forks the hash | the package `hash/md5`: `init` (every shell); `update` and `final` (default for bash 3.2 and later, `.zsh`, `.sh`); internal `_blocks` (the K, G and S tables and one arithmetic command per round in bash, one generated expression per block in `_blocks.zsh` and `_blocks.sh`) and `_state`, each with the same three files; `fs.file.md5` streams a file through them |
| `crypto.hash.sha1.bytes IN OUT` | SHA-1 (20 bytes, FIPS 180-4; for formats that name it, such as git object ids, and for old checksums only: it is broken as a collision-resistant hash) | `hash/sha1/bytes`: one portable file, `init`, `update` with all of IN, `final` |
| `crypto.hash.sha1.init STATE`, `.update STATE CHUNK`, `.final STATE OUT` | SHA-1 a piece at a time: STATE is one variable of text (`H0..H4 TOTAL CARRY...`, decimal, six to 69 words), the up to 63 unused bytes wait for the next call, and `final` spends it; a copy forks the hash | the package `hash/sha1`: `init` (every shell); `update` and `final` (default for bash 3.2 and later, `.zsh`, `.sh`); internal `_blocks` (the four round constants and one arithmetic command per round in bash, one generated expression per block in `_blocks.zsh` and `_blocks.sh`) and `_state`, each with the same three files |
| `crypto.hash.hmac.bytes KEY MSG OUT` | HMAC-SHA256 | `hash/hmac/bytes`: portable pure shell; `.bash`, `.zsh`; `bytes.sh`: POSIX sh over the sh SHA-256 |
| `crypto.hash.hmac.init KEY STATE`, `.update STATE CHUNK`, `.final STATE OUT` | HMAC-SHA256 a piece at a time: STATE is the inner SHA-256 state (fed the key XOR ipad block), a `/` and the 64 key XOR opad bytes; `final` spends it | the package `hash/hmac`: one portable file each, on `crypto.hash.sha256.init/update/final` and `.bytes` (the work is in the SHA-256 files) |
| `crypto.hash.hkdf SALT IKM INFO LENGTH OUT` | HKDF-SHA256 (RFC 5869) | `hash/hkdf`: portable pure shell; `hkdf.sh`: POSIX sh over the sh HMAC |
| `crypto.hash.md_pad ARRAY BLOCK LENBYTES [TOTALBYTES]` | append Merkle-Damgard padding (BLOCK 64/128, LENBYTES 8/16); TOTALBYTES, for `crypto.hash.sha256.final`, is the whole message's length when ARRAY holds only its last partial block | `hash/md_pad`: portable pure shell; `md_pad.sh`: POSIX sh on proxies |
| `crypto.cipher.aes KEY BLOCK OUT` | AES-128, one 16-byte block, encryption only | `cipher/aes`: portable pure shell; `cipher/aes.sh`: POSIX sh, same scalar algorithm |
| `crypto.aead.gcmseal KEY IV AAD PT OUT TAG` | AES-128-GCM encryption; 16-byte tag in TAG | `aead/gcmseal`: portable pure shell; `aead/gcmseal.sh`: POSIX sh, bit-at-a-time GHASH over scalars |
| `crypto.aead.gcmopen KEY IV AAD CT TAG OUT` | AES-128-GCM decryption; status 1 for a bad tag | `aead/gcmopen`: portable pure shell (also used under sh, through gcmseal.sh's decrypt helper) |
| `crypto.kx.x25519 SCALAR U OUT` | X25519 (RFC 7748), 32 bytes each | `kx/x25519`: portable pure shell; `kx/x25519.sh`: POSIX sh, eval'd assignment templates |
| `crypto.sig.ecdsa QX QY SIG DIGEST` | ECDSA P-256 / P-384 check; status 1 for an invalid signature | `sig/ecdsa`: portable pure shell; `sig/ecdsa.sh`: POSIX sh, generated arithmetic compiled to `eval`'d assignments |
| `crypto.sig.rsa_pkcs1 N E SIG DIGEST` | RSA PKCS#1 v1.5 check, SHA-256 or SHA-384 digest | `sig/rsa_pkcs1`: portable pure shell; `sig/rsa_pkcs1.sh`: POSIX sh |
| `crypto.sig.rsa_pss N E SIG DIGEST` | RSA-PSS check (SHA-256, MGF1-SHA-256, 32-byte salt) | `sig/rsa_pss`: portable pure shell; `sig/rsa_pss.sh`: POSIX sh |
| `crypto.asn1.der_read ARRAY POS TAG OFF LEN NEXT` | one DER element: tag, contents offset and length, next offset | `asn1/der_read`: portable pure shell; `asn1/der_read.sh`: POSIX sh |
| `crypto.asn1.oid_text ARRAY OFF LEN OUT` | a DER OBJECT IDENTIFIER in dotted form | `asn1/oid_text`: portable pure shell; `asn1/oid_text.sh`: POSIX sh |
| `crypto.x509.verify HOST CABUNDLE CHAINFILE` | certificate chain and hostname check; reason in `X509_ERROR` | one file, on `x509/_common` (`verify.sh` under sh) |
| `crypto.x509.verify_chain HOST CABUNDLE CHAIN [LEAFMAP]` | the same for an array of hex DER certificates | one file, on `x509/_common` (`verify_chain.sh` under sh) |
| `crypto.x509.parse DER MAP` | a certificate's fields into a data.map | one file, on `x509/_common` (`parse.sh` under sh) |
| `crypto.x509.pem_read FILE ARRAY` | the certificates of a PEM file, as hex DER | one file, on `x509/_common` (`pem_read.sh` under sh) |
| `crypto.x509.hostmatch MAP HOST` | HOST against a parsed certificate's subjectAltName | one file, on `x509/_common` (`hostmatch.sh` under sh) |

The arguments are names of byte arrays, except where a map, a file, a host or a number is listed.
Status 0 ok; 1 as listed; 2 a bad argument count or an input that is not a byte array. The groups
with more to say have their own design docs: `sig/DESIGN.md`, `asn1/DESIGN.md`, `x509/DESIGN.md`.

`crypto.util` (internal) is `__crypto_zchunk` and the porter of the `.bash` files
(`__crypto_zport_mark`, `__crypto_zport_new`, `__crypto_zport`, `__crypto_zeval`) in `util.zsh`
(below); there is no `util.bash`. The default `util` has the native/proxy array bridge of the bash 3.2
sig and x509 defaults (`__crypto_na_in`, `na_out`, `na_sync`, `na_fromhex`, `na_tohex`, `na_eq`),
which nothing in bash 4.3+ calls. `util.sh` is the sh form of that bridge: `na_in` and `na_out` copy
between proxy arrays, `na_sync` is a no-op, and `na_fromhex`, `na_tohex` and `na_eq` wrap `data.bytes.*`.
The byte helpers the crypto, x509 and tls code shared are the general data.bytes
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
  library's DESIGN.md.   `hash/hkdf`'s bash and zsh files now use `data.array.local`, `fill`, `append`, `slice` and
  `length` for their block and label arrays (measured here: 19.1 ms to 20.1 ms per call in bash 5,
  9.2 ms to 9.4 ms in zsh; the portable default already used `data.array.*` for its output), and
  `hash/sha384/bytes.bash` declares its working arrays with `data.array.local`. The
  hot primitives keep native arrays in their per-shell files: SHA message schedules and state,
  AES/GHASH tables, X25519 limbs, and the bignum/Montgomery code, where a call per element would
  dominate the arithmetic (see the timings in this file, sig/DESIGN.md, asn1/DESIGN.md and
  x509/DESIGN.md). The x509 DER walk and the asn1 readers have their own measured exceptions; the
  bash 3.2 default bridges proxies and native arrays through `crypto/util`. There are no native arrays
  in the sh variants: hash, cipher, aead, kx, asn1, sig and x509 all work on `data.array.*` proxies.
- **Who makes the arrays.** The public functions refuse an output that is not a data.array (only
  `data.array.global` and `data.array.local` make arrays; see lib/data/array/DESIGN.md). Inside the
  modules, working arrays are declared with `data.array.local` in the function that uses them, and
  tables built at load (the SHA-384 constants, the X25519 inversion chain, the TLS and X.509 state) are
  made once with `data.array.isarray NAME || data.array.global NAME`. The sh-only private helpers that
  write a result through a name (`__crypto_na_copy`, `__crypto_sig_ff_from_bytes` and the other
  `.sh` converters) make that array themselves when it is new, as they always did: under dash every
  emulated array is global anyway, and their callers are the modules' own functions.
- **The fast files are bash-only, but the defaults are no longer stubs.** The pure code was written for
  bash's namerefs and integer arrays and runs hot loops (AES rounds, field multiplication) as single
  large arithmetic expressions. The `.bash` files keep that form; bash 3.2 gets the extensionless
  defaults, which keep the same expressions but copy nameref arguments in and out with `eval` and work
  on native arrays. Under sh the `.sh` variants keep the same algorithms on `data.array.*` proxies:
  dash has neither a comma operator nor expression-valued arithmetic, so generated hot loops are
  compiled once into semicolon-separated assignments and run with `eval` (`sha256/_blocks.sh`, `x25519.sh`,
  `ecdsa.sh`). Where `data.bytes.*` writes its `NAME__a_N` representation, the defaults convert at the
  boundary. `hash/_common` holds `__crypto_hash_copy_in`, the input bridge of the bash defaults
  (`sha256/update`, `sha384/bytes`, `hmac/bytes`); it accepts either the proxy form or a native array on
  input and writes both on output. (Its proxy-to-proxy `_common.sh` went with the sh one-shot SHA-256
  it served, when `sha256.bytes` became init + update + final: no sh file uses it.) The bash 3.2 defaults cost about 2.1 ms for SHA-256, 3.0 ms for SHA-384 and
  8 ms for HMAC-SHA256 (bash 3.2 POSIX mode, Apple silicon), against 1.2 ms, 1.8 ms and 4.7 ms in
  the pure-bash files; real dash figures are in the sh section below.
- **Merkle-Damgard padding is shared.** SHA-256 and SHA-384 used six copies of the same 0x80/zeros/
  bit-length rule. `crypto.hash.md_pad ARRAY BLOCK LENBYTES` is the public form: the bash, zsh and
  bash 3.2 files call it on their native message array, and `md_pad.sh` reads and writes proxies.
  For a 3-byte message it costs about 0.2 ms (bash), 0.06 ms (zsh), 0.7 ms (bash 3.2) and 0.85 ms
  (dash), including the test's array reset. MD5 needs the same 0x80/zeros rule with a LITTLE-endian
  bit-length field, so it cannot use md_pad: each `md5/final` appends the eight length bytes itself
  (about 2.6 ms one-shot in bash 5, 0.8 ms in zsh, 4.0 ms in bash 3.2 and dash, for one block).
  SHA-1's length field is big-endian, so `sha1/final` calls `md_pad` as SHA-256 does.
  The RFC 1321 vectors and every length from 0 to 142 (a subset under dash), checked against Python's
  `hashlib`, cover all four shells.
- **Digest serialization is shared too.** The six SHA files used their own big-endian loops to turn
  `_H` into the digest. They now call `data.bytes.fromwords 4|8 OUT be ...` straight into the caller's
  array; it validates each word with `m.fix.toword` and writes the byte array once, so a failed call leaves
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
- **sha1 is sha256's package with MD5's rotations.** The state is `H0..H4 TOTAL CARRY...` (six to 69
  words), padding is `md_pad`'s big-endian length field, and the digest leaves through
  `data.bytes.fromwords 4 OUT be`, so `init`, `update`, `final` and `bytes` are sha256's with five words
  instead of eight. The compression is 80 rounds of `t = rotl5(a) + f + e + K + w[i]`, with `f` and
  `K` by quarter of the round (Ch, parity, Maj, parity). A left rotate needs no doubling trick (x is
  below 2^32, as in MD5), and the rotate of `a` by 5 is left unmasked: its bits above 31 cannot reach the
  low 32 bits of the sum, which is masked. The five registers rotate by renaming, as in sha256's eight:
  the new `a` is written over the name that held `e`, and `b` is rotated in place as the new `c`; 80 is a
  multiple of 5, so the names are back where they started after the last round (`_blocks.zsh`,
  `_blocks.sh`; the bash file moves them in one command per round instead). The circular buffer of 16
  words reads w[i-3], w[i-8] and w[i-14] at `(i+13)`, `(i+8)` and `(i+2)` mod 16 and overwrites w[i-16].
  Checked against the FIPS 180-4 vectors, against Python's `hashlib` for every length from 0 to 260 in
  bash 5, bash 3.2 and zsh (0 to 140 in the unit tests, a subset under dash), and fed in pieces of 1,
  63, 64 and 65 bytes. One-shot, 3 bytes, on Apple silicon: bash 2.3 ms, bash 3.2 3.6 ms, zsh 0.9 ms,
  dash 3.2 ms; the generated dash block is 15.6 KB. Not for new designs: SHA-1 has practical
  collisions, and is here for formats that name it, as MD5 is.
- **Hot paths are generated arithmetic expressions.** The cost of bash code is the number of commands
  and function calls, not the amount of arithmetic inside one `((...))`. So each hot path is one long
  comma expression kept in a variable and evaluated inline (`((__CRYPTO_CIPHER_AES_ENC))`): an
  expression that names a variable holding an expression evaluates it in place, with no function call.
  The expressions are generated from short templates on first use
  (`__crypto_cipher_aes_ttable_init`, `__crypto_aead_gcm_init`, `__crypto_kx_x25519_init`; about 14 ms
  once for x25519) rather than written out, which keeps the files readable. They read and write the
  caller's local variables by fixed names (`_ae_x0`, `_gc_zh`, `_p0` ...): that is passing data through
  names, accepted here, inside one module family, because it is what removes the function calls. Every
  such expression ends in `,1` so that its status is 0 under `set -e`. Dash cannot use that form:
  `$((a,b))` is a syntax error and `x='a=1,b=2'; $((x))` fails, so the `.sh` variants generate the same
  templates as semicolon-separated `var=$((...))` assignments and run them with one `eval` per block
  or ladder step.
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
  bounds that keep it from overflowing are in the comment at the top of `kx/x25519.bash`. The
  `.sh` variant builds the same templates as semicolon-separated `$((...))` assignments (dash has
  no comma operator), eval'd once per ladder step and once per inversion-chain entry; its byte
  arrays stay `data.array.*` proxies.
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
| `hash/sha256/_blocks.zsh`, `hash/sha384/bytes.zsh`, `hash/md5/_blocks.zsh`, `hash/sha1/_blocks.zsh` | the round constants, the padding helper | the whole hash: one generated expression per block (below) |
| `hash/hmac/bytes.zsh`, `hash/hkdf.zsh` | the zero block; `__crypto_hash_hkdf` | `hmac`; `hkdf_extract`, `hkdf_expand`, `hkdf_label` |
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
     a -2^63 entry stored as the expression `(-9223372036854775807-1)` by `m.fix.wordfix` (one key in
     about 2^60). 64-bit constants are converted once with `m.fix.toword` (`hash/sha384/bytes.bash`: the
     round constants and the initial value, built with `data.array.map` and shared with `sha384.zsh`).
   4. *A `local -i` variable assigned a hex literal prints as `16#...`*, which MD5's generated round
      constants would put in the state text (`case` then rejects it on the next update).
      `md5/_blocks.zsh` converts each constant with an arithmetic expansion first, and writes the
      state words through `$(( ... ))` as well.
- **SHA-256 and SHA-384: one expression per block.** With the words in scalars a round cannot index
  them, so the compression of a block (loading the sixteen words, all rounds with the schedule in a
  circular buffer of 16, adding into `_H0`..`_H7`) is generated once, as one expression
  (`__CRYPTO_HASH_SHA256_BLOCK`, `__CRYPTO_HASH_SHA384_BLOCK`, cut by `__crypto_zchunk`). Each round
  renames a..h instead of moving them and the constants are literals. For sha256 this is ~1.6 times
  faster than running sha256.bash's per-round expressions in zsh (4 KB: 24 ms against 39 ms).
  MD5 uses the same form, with the message-word indices and rotation counts as literals
  (`__CRYPTO_HASH_MD5_BLOCK`): about 0.8 ms for a block, one-shot.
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
| md5, one block | 0.8 ms | 2.6 ms |
| sha1, 3 bytes | 0.9 ms | 2.3 ms |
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

## sh (dash)

`SHLIBS_SHELL_INT=sh` loads the `.sh` files below before the extensionless defaults. They keep the same
public names and algorithms but work on `data.array.*` proxies: there are no native arrays, `[[ ]]`,
`(( ))`, `${x:i:n}` or process substitutions. `crypto.util.sh` supplies the proxy bridge. Generated
arithmetic is compiled once into semicolon-separated assignments and run with `eval`, because dash
rejects both comma expressions and expression-valued arithmetic.

| group | sh files | note |
|---|---|---|
| hash | `md_pad.sh`, `sha256/_blocks.sh`, `sha256/_state.sh`, `sha256/update.sh`, `sha256/final.sh`, `sha384/bytes.sh`, `md5/_blocks.sh`, `md5/_state.sh`, `md5/update.sh`, `md5/final.sh`, `sha1/_blocks.sh`, `sha1/_state.sh`, `sha1/update.sh`, `sha1/final.sh`, `hmac/bytes.sh`, `hkdf.sh` | the SHA-256, SHA-1 and MD5 block expressions over positional parameters (MD5's length field is little-endian, so md5.final.sh builds its own padding); HMAC and HKDF chain through the sh SHA-256 |
| cipher / aead | `cipher/aes.sh`, `aead/gcmseal.sh` | scalar AES; `gcmopen` is unchanged and uses the decrypt helper from `gcmseal.sh`, whose GHASH is bit-at-a-time |
| kx | `kx/x25519.sh` | the same ten-limb field arithmetic; ladder and inversion templates are eval'd assignments |
| asn1 | `asn1/der_read.sh`, `oid_text.sh` | `data.array.*` proxies throughout |
| sig | `sig/_common.sh`, `ecdsa.sh`, `rsa_pkcs1.sh`, `rsa_pss.sh` | the same curve/RSA arithmetic, compiled to `eval`'d assignments; `__crypto_sig_sh_compile` replaces `#` placeholders with limb indices |
| x509 | `_common.sh` and five public `.sh` wrappers | each wrapper sources its extensionless file; `_common.sh` uses proxies and imports the signature modules lazily |

`ecdsa.sh`'s two slow wrappers delegate to the fast verifier rather than supplying an independent
array fallback (dash has no native arrays); the test vectors do not exercise the exceptional path
where the fast code returns status 2.

Measured under dash on the same machine (`test/run.sh -v`):

| | sh |
|---|---|
| `md_pad`, 3 bytes | 0.85 ms |
| `sha256` / `sha384`, 3 bytes | 3.3 ms / 8.3 ms |
| `md5`, one block | 4.0 ms |
| `sha1`, 3 bytes | 3.2 ms |
| `hmac` / `hkdf` | 19.1 ms / 40.9 ms |
| `aes`, key schedule + one block | 1.9 ms |
| `gcmseal` / `gcmopen`, one block | 27.7 ms / 45.1 ms |
| `x25519` | 272 ms |
| `der_read` / `oid_text` | 57 us / 301 us |
| `ecdsa`, P-256 | 0.84 s |
| `rsa_pkcs1` / `rsa_pss`, RSA-2048 | 2.25 s / 2.42 s |
| `x509.verify` / `x509.parse` | 0.62 s / 109 ms |

The GCM cost is 128 eval'd GHASH bit steps per block, since dash has neither the 64-bit word pairs
nor comma expressions. The sh SHA-256 was checked against Python `hashlib` over 225 inputs including
in-place output and the block boundaries, AES-GCM against Python `cryptography` on 14 random cases,
and the x509 parse/hostmatch output against bash on the generated P-256, P-384 and RSA fixtures.

Tests: `test/unit/crypto/{hash,aead,cipher,kx,sig,asn1,x509}` (vectors from FIPS 180-4, RFC 4231, RFC 5869,
FIPS 197, the GCM spec and RFC 7748; the signature vectors in `test/support/sig_vectors.txt`;
`test/unit/crypto/_helpers.sh` has `pure_crypto`, `only_pure`, `h`, `hx` and `xh` (a native array as
well for the internal functions of the portable defaults, but proxy-only under sh); x509 tests use
`test/support/certs.sh`).
The zsh files were also checked
against the bash ones on 374 random inputs (every SHA length from 0 to 140 and around the block
boundaries, HMAC keys around 64 bytes, HKDF lengths, GCM AAD and data lengths around 16, tampered
tags, X25519 points), byte for byte, and under `set -e` and a caller's `ksh_arrays`.
