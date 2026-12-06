<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/crypto/asn1: reading DER

The two DER (ASN.1 Distinguished Encoding Rules) readers that `crypto.sig` (an ECDSA signature is a DER
SEQUENCE of two INTEGERs) and `crypto.x509` (a certificate is DER from end to end) need, on byte arrays
(lib/data/bytes). They were `__crypto_x509_der_read` and `__crypto_x509_oid_text`, inside
crypto/x509; they became a module of their own when the signature code left x509 and both needed them.

| function | meaning |
|---|---|
| `crypto.asn1.der_read ARRAY POS TAGVAR OFFVAR LENVAR NEXTVAR` | the element at offset POS: its tag byte, the offset and length of its contents, the offset after it |
| `crypto.asn1.oid_text ARRAY OFF LEN OUTVAR` | an OBJECT IDENTIFIER's contents in dotted form (`1.2.840.10045.4.3.2`) |

Status 0; 1 for bytes that are not valid DER of that kind (the output variables are then left alone); 2
for a wrong argument count, a bad name, or an offset or length that is not a number.

To walk a structure, read the outer element and then read inside it from OFFVAR, moving to NEXTVAR
each time; the contents of a constructed element (SEQUENCE, SET, a context tag) are the elements
inside it:

```sh
crypto.asn1.der_read SIG 0 tag off len next             # SEQUENCE
crypto.asn1.der_read SIG "$off" tag roff rlen next      # INTEGER r
crypto.asn1.der_read SIG "$next" tag soff slen next     # INTEGER s
```

## Files

| file | shells | notes |
|---|---|---|
| `der_read.bash`, `oid_text.bash` | bash | namerefs; for bash 3.2 to 4.2 a block at the end of each file reads a native array or a `data.array.*` proxy into a native copy (`__crypto_na_in`, crypto/util) |
| `der_read.zsh`, `oid_text.zsh` | zsh | the `.bash` file, rewritten as it is read (`__crypto_zport_*`, crypto/util.zsh) |
| `der_read`, `oid_text` | sh | POSIX, `data.array.*` proxies throughout (no native arrays) |

## Decisions

- **Only DER, and only what certificates use.** One-byte tags (tag numbers below 31: every universal
  type and the context tags of X.509), definite lengths of up to four bytes, in their shortest form.
  A long tag, an indefinite length (`80`), a length in more bytes than it needs, or one longer than
  the array is status 1: BER leniency is a source of certificate-parsing bugs.
- **The tag is the whole first byte** (class, constructed bit and number together: SEQUENCE is 48,
  `[3]` constructed is 163), which is how the x509 code compares them.
- **`oid_text` decodes the first sub-identifier fully.** The first sub-identifier is 40·X + Y; for
  X = 2 it can take more than one byte (2.999 is `88 37`). The x509 code it came from read only one
  byte there; no OID it uses is affected, but the general function would have been wrong.
- **Output variables are checked** (`shlibs.isvarname`), even though the x509 parser calls `der_read`
  about 70 times per certificate: about 60 us per call in bash 5 with the checks, and well under 1 ms
  of a certificate's parse.
- **Arrays**: the `.bash` files (and their zsh porters) keep native byte arrays and native indexing
  under the performance exception in AGENTS.md. They were changed to `data.array.length` /
  `data.array.get` and measured with `test/run.sh -j 1 -v` (best of 3, 500 calls), then restored:
  `der_read` went from 85 us to 254 us in bash 5 and 106 us to 248 us in zsh; `oid_text` went from
  139 us to 730 us in bash 5 and 119 us to 581 us in zsh. Each call would add several
  `data.array.*` calls plus a `retvar` for bytes that the native code reads in one subscript; the x509
  parser calls `der_read` about 70 times per certificate. The bash 3.2 to 4.2 functions convert through
  `crypto/util`'s `__crypto_na_in` and use native arrays, while the sh defaults read the
  `data.array.*` proxies directly with no native copy. Under dash the measured cost is about 57 us
  for `der_read` and 301 us for `oid_text` per call.

Tests: `test/unit/crypto/asn1` (short and long lengths, non-minimal and indefinite lengths, past the
end, a high tag number; known OIDs and 2.999.3), in all four test shells.
