# lib/crypto/x509: certificates

Parsing X.509 certificates and checking a chain and a host name, on byte arrays (lib/data/bytes),
from bashcurl's `bash_cert.sh` (`bcert_` became `__crypto_x509_`, `BCERT_ERROR` `X509_ERROR`). Pure
bash 4.3+, pure zsh (the bash file adapted as it is read), a portable default for bash 3.2, and a
POSIX sh port using `data.array.*` proxies; no openssl.

| function | meaning |
|---|---|
| `crypto.x509.verify HOST CABUNDLE CHAINFILE` | check the PEM chain in CHAINFILE (leaf first) for HOST against the PEM trust anchors in CABUNDLE |
| `crypto.x509.verify_chain HOST CABUNDLE CHAIN [LEAFMAP]` | the same for an array of DER certificates in hex (a TLS Certificate message); the leaf's fields into the map LEAFMAP |
| `crypto.x509.parse DER MAP` | one DER certificate's fields into a data.map (names, key, validity, extensions; keys listed in `parse`) |
| `crypto.x509.pem_read FILE ARRAY` | every certificate of a PEM file, as DER in hex |
| `crypto.x509.hostmatch MAP HOST` | HOST against the subjectAltName of a parsed certificate (RFC 6125 rules) |

Status 0; 1 invalid, with the reason in `X509_ERROR` (for example `certificate hostname does not match`,
`cannot read nope.pem`); 2 for a wrong argument count, a bad name, or a MAP that is not a map.

What `verify` and `verify_chain` check: the DER of each certificate (an unknown critical extension is
rejected), the validity dates, HOST against the subjectAltName DNS names (a leading `*.` matches one
label) or IP addresses (a SAN is required; the common name is not used), extended key usage serverAuth
and key usage digitalSignature on the leaf when present, issuers that are CAs (with keyCertSign when
key usage is present), issuer/subject linking to an anchor in CABUNDLE, and the signatures: ECDSA
P-256 and P-384 with SHA-256/384, RSA PKCS#1 v1.5 with SHA-256 or SHA-384 (sha256WithRSAEncryption,
sha384WithRSAEncryption) and PSS with SHA-256 (`crypto.sig`).

## Files

| file | shells | what |
|---|---|---|
| `verify`, `verify_chain`, `parse`, `pem_read`, `hostmatch` | all but sh | the public functions: check the arguments, call the `_impl` (or matching) function of `_common` |
| `verify.sh`, `verify_chain.sh`, `parse.sh`, `pem_read.sh`, `hostmatch.sh` | sh | the same public functions: each sources its extensionless file, which checks the arguments and calls `_common.sh` |
| `_common.bash` | bash 4.3+ | everything else: `cert_parse`, `tomap`, the PEM reader, the chain walk, the name and time checks |
| `_common.zsh` | zsh | `_common.bash`, rewritten for zsh as it is read (crypto/util.zsh: `__crypto_zport_mark`, `__crypto_zport_new`) |
| `_common` | bash 3.2 | portable port of `_common.bash`: `eval` copies instead of namerefs, native arrays, `__crypto_na_*` (crypto/util) at the boundaries |
| `_common.sh` | sh | POSIX port of `_common.bash`: `data.array.*` proxy arrays throughout, `__crypto_na_*` at the data.bytes/crypto.hash boundaries; the signature modules are imported lazily, only for a chain check |

lib/net/tls uses `verify_chain` (with a LEAFMAP) and `parse`; it no longer calls internal functions.

## Decisions

- **Split out of one file (this layout).** `verify.bash` was 1,900 lines holding five things: big-number
  arithmetic, the signature algorithms, DER and IP helpers, X.509 itself and two TLS 1.3 functions. The
  signatures and their arithmetic are now `crypto.sig`, DER reading `crypto.asn1`, the IP canonicaliser
  `net.ip.tohex`, the Certificate-message parser and the CertificateVerify check lib/net/tls's own
  (`__net_tls_certificate_list`, `__net_tls_certificate_verify`). What is left here is X.509, with a
  public API in place of the internal functions and globals (`__CRYPTO_X509_PEER_HEX`, the leaf's key
  in `__CRYPTO_X509_RSA_N` ...) that net/tls used to read.
- **Internal state, public outputs.** `__crypto_x509_cert_parse` still fills `__CRYPTO_X509_*` globals
  (two dozen fields, a dozen of them arrays): the chain walk parses certificates one after another and
  reads a few fields of each, and copying all of them into a map every time would cost more than the
  parse. Only the public functions turn them into caller-named results (`__crypto_x509_tomap`: the map
  `parse` documents; arrays for `pem_read`), so no caller depends on them.
- **The leaf's map comes from the chain walk.** `verify_chain HOST CA CHAIN LEAFMAP` fills LEAFMAP right
  after it parses the leaf, so a caller that needs the leaf's key afterwards (TLS, for CertificateVerify)
  does not parse it twice.
- **The CA bundle is not decoded.** `__crypto_x509_pem_b64` keeps each certificate's base64 text; to
  find an issuer, the wanted name is base64-encoded at the three possible alignments
  (`__crypto_x509_b64_needles`) and only certificates whose text contains one of them are decoded and
  parsed. Decoding all of a system bundle (over a hundred certificates) took about 4 s.
  `__crypto_x509_b64_hex` stays here rather than using `data.bytes.b64dec`: it decodes eight characters
  per step in bash, which the general default does not.
- **Path building does not reuse a certificate.** Issuers sent with the chain are tried first, and one
  already on the path is skipped. Before, a chain that ended in its own self-signed root (servers send
  that) found the root as its own issuer again and again: nine signature checks (six seconds), then
  "certificate chain is too deep". Now the root, as a child, is matched to the anchor in CABUNDLE.
- **The clock is `time.now`.** The bash file read `${EPOCHSECONDS:-0}`, which bash has only from 5.0:
  bash 4.3 and 4.4 got 0, and every certificate was "outside its validity period". Validity times are
  converted by `time.epochutc` (which also refuses a day the month does not have), and the text of a
  name or time by `data.bytes.tostr`, after a check that every byte is printable ASCII.
- **DNS names with a space are rejected.** `parse` gives the SAN names as one space-separated value, as
  data.map holds strings; a dNSName cannot contain a space (it is LDH plus `*`), so a certificate with
  one is malformed and refused instead of being split into two names.
- **IP names** are compared as hex (`net.ip.tohex`), so any spelling of an address matches; an
  IPv4-mapped IPv6 address is not the IPv4 address.
- **Portable default (bash 3.2)**: the sh byte and hash functions use `data.array.*` proxy variables
  (`NAME__a_N`), while `_common` works on native arrays; `__crypto_na_in` / `__crypto_na_out` /
  `__crypto_na_sync` (crypto/util) convert at the public boundary and around data.bytes and crypto.hash
  calls, and arrays given back (`pem_read`) are written in both forms. Hostname and SAN names are
  lowercased by `str.lower`, which uses shell code for ASCII in bash 3.2 and sh.
- **`_common.sh` (sh)**: a POSIX port with no native arrays: DER contents are sliced into proxy
  arrays and read in place by `crypto.asn1.der_read` / `oid_text`; loops use scalar offsets, and the
  base64 and time helpers use parameter expansion and decimal-stripping arithmetic (dash treats a
  leading `0` as octal). `data.bytes`, `crypto.hash` and `crypto.sig` take the same proxies at their
  boundaries, and `pem_read` returns proxy arrays. The signature modules are imported inside
  `__crypto_x509_cert_signature_check`, so `parse`, `pem_read` and `hostmatch` do not load them at
  all; the calls there use the implementation names because the aliases would be made only after
  the function was read. Error strings, status codes, map keys and array outputs are the same as in
  `_common.bash`.
- **`_common.bash` (and its zsh porter) keep native arrays for the DER walk** under the performance
  exception in AGENTS.md. A measured `data.array.slice` call costs about 129 us here against 18 us for
  `${a[@]:10:20}` on the same 100-byte array in bash 5; the parser takes about 15 such slices per
  certificate, against the ~9 ms parse time in the table below. The bash 3.2 default already works on
  native arrays converted at the boundaries (above); the sh port above has no such shortcut. The five
  public wrapper files use
  `data.array.local`, `fill`, `length` and `slice` for their small copy-in/copy-out arrays; the zsh
  porter keeps that form. `crypto.sig`'s fast files do use `data.array.slice`/`fill`: they take only a handful of
  slices per signature check.

## zsh: _common.bash, adapted when it is loaded

`_common.zsh` does not repeat `_common.bash`: it sources it (zsh parses all of it), then rewrites each
`__crypto_x509_*` function it defined from the text zsh made of it (`${functions[NAME]}`). The rules
(namerefs to local copies written back in an `always` block, bash options, the syntax zsh does not share,
and the grouping of long generated expressions) are in crypto/util.zsh, shared with crypto.sig and
crypto.asn1, which are ported the same way; the AGENTS.md gotcha list names them too. A change to
`_common.bash` reaches zsh by itself; one that brings in new bash-only syntax needs a rule in
`__crypto_zport`.

## Performance

| (Apple silicon) | bash 5.3 | zsh 5.9 | bash 3.2 | sh |
|---|---|---|---|---|
| `crypto.x509.verify`, the P-256 test chain | 0.34 s | 0.44 s | 0.49 s | 0.62 s |
| `crypto.x509.parse`, the test leaf | 9 ms | 8 ms | 18 ms | 109 ms |
| `crypto.x509.pem_read`, one certificate | 2.5 ms | 1.9 ms | 7.6 ms | 8.1 ms |

Most of a verify is the leaf's one P-256 signature (crypto.sig); a trust anchor's own signature is not
checked. Before this layout the same chain took 0.35 s in bash, 0.44 s in zsh and 0.92 s in sh. The
sh parser reads every byte through `data.array.*` proxies rather than native slices, which is why its
parse figure is 109 ms and its test budget is 500000 us; the budgets in this column are otherwise set
from these figures.

Tests: `test/unit/crypto/x509` (certificates from `test/support/certs.sh`, which need openssl to be made:
the P-256 test CA and leaf, another CA, and from `make_more_certs` a P-384 leaf and an RSA CA and leaf;
a chain sent with its root, issuers in another order, every map key of `parse`, host and IP matching);
in all four test shells. The signature vectors are crypto.sig's.
