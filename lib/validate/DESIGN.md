<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/validate: validators for common data types

Predicates for values that arrive as text: network addresses, names, identifiers and scalar
formats. Every function takes exactly one argument and returns only a status: 0 means valid, 1 means
invalid, 2 means the wrong number of arguments. Nothing is printed and no output variable is used.
No function starts a process, so the whole library works in bash 5, bash 3.2, zsh and POSIX sh
without `regex.match` (whose sh default forks `awk`).

```sh
shlibs.import validate
validate.ipv4 192.0.2.1 && echo address
validate.email 'user@example.com' || echo bad
validate.cidr 2001:db8::/32 && echo prefix
```

## Functions

| function | accepted form |
|---|---|
| `validate.ipv4 IP` | four decimal octets, 0-255, no leading zeros |
| `validate.ipv6 IP` | RFC 4291 text form: 8 hex groups, at most one `::`, optional IPv4 tail; no zone id |
| `validate.ip IP` | IPv4 or IPv6 |
| `validate.cidr PREFIX` | IPv4 `/0..32` or IPv6 `/0..128`; host bits need not be zero |
| `validate.ipv4cidr`, `validate.ipv6cidr` | the two halves of `validate.cidr` |
| `validate.netmask MASK` | dotted-quad mask whose 1 bits are contiguous from the left |
| `validate.mac ADDRESS` | 48-bit MAC: `aa:bb:cc:dd:ee:ff`, `aa-bb-...`, `aabb.ccdd.eeff`, or 12 hex digits |
| `validate.eui64 ADDRESS` | the same four forms for 8 octets / 16 hex digits |
| `validate.label LABEL` | one DNS label: 1-63 ASCII letters, digits and hyphens, no hyphen at either end |
| `validate.hostname HOST` | one or more labels; a single trailing dot is accepted and ignored |
| `validate.fqdn HOST` | at least two labels, and the last one contains a letter |
| `validate.email EMAIL` | RFC 5322 dot-atom or quoted local part, then a hostname or a bracketed IP literal |
| `validate.uri URI` | `scheme:` followed by printable ASCII with well-formed `%HH` escapes |
| `validate.url URL` | `scheme://authority` with optional userinfo, port, path, query and fragment; IPv6 hosts are bracketed |
| `validate.uuid UUID` | canonical `8-4-4-4-12`, bare 32 hex digits, `{...}` or `urn:uuid:`; hex may be upper case |
| `validate.uuidv4 UUID` | a UUID whose version nibble is 4 and variant nibble is 8, 9, a or b |
| `validate.port PORT` | decimal 0-65535, no leading zeros |
| `validate.integer INT` | optional `+` or `-` and decimal digits; leading zeros are allowed |
| `validate.number NUMBER` | decimal with optional fraction and exponent (`-2.5E-2`, `.5`, `1.`); no `inf` or `nan` |
| `validate.float TEXT` | `validate.number`, or `inf`, `infinity` or `nan` with an optional sign, in any case; no hex floats, underscores or white space |
| `validate.uinteger INT` | `validate.integer` without a minus sign: not negative (`0`, `+7`) |
| `validate.unumber NUMBER` | `validate.number` without a minus sign: not negative (`2.5`, `1e-3`) |
| `validate.udecimal TEXT` | digits, optionally `.` and digits (`5`, `0.25`, `3.000`); no sign, exponent, `inf`/`nan`, `.5` or `5.`: a seconds value for `sleep` and `read -t` |
| `validate.hex HEX` | optional `0x`/`0X` and an even number of hex digits |
| `validate.base64 TEXT` | RFC 4648 standard Base64, padding required |
| `validate.base64url TEXT` | Base64url (`-` and `_`), padding optional; length mod 4 is not 1 |
| `validate.bool TEXT` | `true/false`, `yes/no`, `on/off`, `1/0`, any case |
| `validate.luhn TEXT` | Luhn check, 1-19 digits; spaces and hyphens are ignored |
| `validate.creditcard NUMBER` | Luhn check, 13-19 digits; no issuer/prefix check |
| `validate.path PATH` | a pathname as text: not empty, no component over 255 bytes (NAME_MAX); the file system is not consulted |

## Files

`_common` holds the parsers: `__validate_isipv4`, `__validate_ipv6_side`, `__validate_isipv6`,
`__validate_isdomain`, `__validate_isemail`, `__validate_isuri`, `__validate_isurl`,
`__validate_isluhn`, `__validate_uuid_canonical`, and small helpers for digits, hex, readable
characters, dotted fields, ranges and percent escapes. The files named after the public
functions define one `__validate_<name>` each: they check the argument count and call the relevant
helper. `__init__` imports `_common` first, then every module. There are no per-shell variants.

Constants set once when `_common` loads are prefixed `__VALIDATE_`: the ASCII sets used for
`atext`, printable characters, hex and Base64 alphabets. Nothing that changes between calls is kept
in a global; helpers work in prefixed locals and return results through status or a caller-named
variable (`__validate_ipv6_side`, `__validate_uuid_canonical`).

## Decisions

- **No process and no regex.** `case`, `${s#pat}`, `${s%pat}`, `${#s}` and `$((...))` are enough for
  every grammar here. The sh implementation of `regex.match` starts `awk`, which would make a simple
  predicate cost as much as a few hundred calls.
- **Strict where ambiguity is possible.** IPv4 octets, ports and CIDR prefixes reject leading zeros
  (`010` is octal in bash arithmetic and ambiguous in addresses). IPv6 group leading zeros are fine.
  Base64 requires `=` padding; Base64url accepts the unpadded form, as RFC 4648 recommends for URLs.
- **IPv6 group counting.** A string may hold at most one `::`; the groups on either side are counted,
  and an IPv4 tail counts as two groups and must be the last field. With `::` the explicit count must
  be at most 7; without it, exactly 8. No conversion of IPv4 tails to hex is needed.
- **Host names are ASCII.** A single trailing dot is ignored; two trailing dots are an error. `fqdn`
  only insists that the last label contain a letter, which rejects `1.2.3.4` without trying to be a
  public-suffix list. International names must be in punycode (`xn--...`) form.
- **Email is syntax, not deliverability.** Exactly one unquoted `@` separates the parts. The local
  part is dot-atom or one quoted string at the very start; quoted-pair escapes are allowed. Domain
  literals must be a bare IP inside brackets (`user@[::1]`). Comments, folding whitespace, SMTPUTF8
  and the `IPv6:` prefix inside brackets are not accepted.
- **`number` and `float` are separate.** `validate.number` is plain decimal text, the form most
  configuration values and JSON numbers take, so it rejects `inf` and `nan`. `validate.float` adds those
  spellings for callers that must accept whatever a floating-point parser would (C99 `strtod`, Python
  `float()`). Python's other extras (underscores, surrounding white space, Unicode digits) and C's hex
  floats are left out on purpose: they are quirks of one implementation, not part of the text form.
- **Luhn and cards are separate.** `validate.luhn` checks the checksum alone over 1-19 digits, so
  the published 11-digit test vector works. `validate.creditcard` adds the 13-19 digit card range.
  Neither checks issuer prefixes or length-by-brand.

Gotchas:

- The printable ASCII set is a literal string checked with `case $SET in *"$char"*)`. A bracket range
  such as `[! -~]` is a syntax error in bash 3.2 and zsh unless the space is escaped, and an escaped
  space then changes the set. A literal string also keeps backslash, `]`, `[`, `$` and backtick safe.
- A `-` inside a bracket expression is put last (`...9-]`, `...9_=-]`), so it is a literal and never
  makes an accidental range.
- Separators in `case` patterns are quoted (`*"$sep"*`) so `.`, `:` and `-` cannot act as patterns.
- zsh does not word-split; callers must quote values containing `[`, `?` or `#` (as with any shell
  glob character).

Tests: `test/unit/validate` has one file per module with value, rejection, argument and `test_perf`
cases; `test/run.sh -v validate` passes in each of the four shells. The `sh` target runs
`/bin/dash` against the portable defaults; all of them pass. The parsers were also
cross-checked against Python `ipaddress` and `uuid` on about 2,500 generated inputs in every shell
(random and boundary IPv4/IPv6/CIDR/netmasks, plus UUID variants). Measured costs range from about
8 us for `bool` and 15 us for `integer`/`label` to about 190 us for `ipv6`, 330 us for `email` and
430 us for the Luhn validators; budgets are set two or more times above the slowest shell.
