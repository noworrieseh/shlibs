<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/ip: IP addresses as data

| function | meaning |
|---|---|
| `net.ip.tohex ADDRESS [OUTVAR]` | the address's bytes as lower-case hex: 8 digits for IPv4, 32 for IPv6 |

Status 0; 1 when ADDRESS is not an IPv4 or IPv6 address (OUTVAR is left alone); 2 for a wrong argument
count or a bad OUTVAR name.

The hex form is the address as an X.509 subjectAltName or a socket address holds it, so it is what to
compare: `::1`, `0:0:0:0:0:0:0:1` and `0::1` all give `000...001`. It came out of crypto/x509
(`__crypto_x509_ip_to_hex`), which compares a URL's host with a certificate's IP names this way.

What it accepts:

- **IPv4**: four decimal parts, 0 to 255, at most three digits each. Leading zeros are decimal
  (`010` is 10), as the x509 code always read them; `inet_aton` would read octal, and also accepts
  `127.1` and a single number, which this does not.
- **IPv6** (RFC 4291 section 2.2): eight groups of one to four hex digits, either case; or fewer
  around one `::`, which stands for at least one group of zeros; the last 32 bits may be written as
  IPv4 (`::ffff:1.2.3.4`, `64:ff9b::192.0.2.33`). No zone index (`%en0`) and no brackets: a caller
  with a URL host strips those first.

An IPv4-mapped IPv6 address is a different address from the IPv4 one (16 bytes against 4): it is not
folded, and a certificate check that wants that has to ask for it.

## Files

One file, `tohex`, for every shell: `case` patterns and `${var%pat}` expansions, no word splitting
(zsh does not split), no substrings (`${x:o:l}` is not POSIX), and the hex digits as variables
(`__net_ip_h0` .. `__net_ip_h15`) rather than a `printf` per byte, which cut the cost by about 40%.

## Performance

About 115 us for an IPv4 address and 250 us for IPv6 in bash 5 (each part is a few commands), 85
and 185 us in zsh. Called once per certificate name check, so not a hot path.

Tests: `test/unit/net/ip/tohex.test.sh` (both families, `::` at the start, middle and end, embedded
IPv4, and 21 malformed addresses), in all four test shells.

`validate.ipv4` and `validate.ipv6` (lib/validate) still have their own parsers: they are predicates
with their own rules for what counts as valid (for example on leading zeros), and were left alone.
