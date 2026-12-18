<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/is: validators for common data types

Predicates for values that arrive as text: network addresses, names, identifiers and scalar
formats. Every function takes exactly one argument and returns only a status: 0 means valid, 1 means
invalid, 2 means the wrong number of arguments. Nothing is printed and no output variable is used.
No function starts a process, so the whole library works in bash 5, bash 3.2, zsh and POSIX sh
without `regex.match` (whose sh default forks `awk`).

```sh
shlibs.import is
is.ipv4 192.0.2.1 && echo address
is.email 'user@example.com' || echo bad
is.cidr 2001:db8::/32 && echo prefix
```

## Functions

| function | accepted form |
|---|---|
| `is.ipv4 IP` | four decimal octets, 0-255, no leading zeros |
| `is.ipv6 IP` | RFC 4291 text form: 8 hex groups, at most one `::`, optional IPv4 tail; no zone id |
| `is.ip IP` | IPv4 or IPv6 |
| `is.cidr PREFIX` | IPv4 `/0..32` or IPv6 `/0..128`; host bits need not be zero |
| `is.ipv4cidr`, `is.ipv6cidr` | the two halves of `is.cidr` |
| `is.netmask MASK` | dotted-quad mask whose 1 bits are contiguous from the left |
| `is.mac ADDRESS` | 48-bit MAC: `aa:bb:cc:dd:ee:ff`, `aa-bb-...`, `aabb.ccdd.eeff`, or 12 hex digits |
| `is.eui64 ADDRESS` | the same four forms for 8 octets / 16 hex digits |
| `is.label LABEL` | one DNS label: 1-63 ASCII letters, digits and hyphens, no hyphen at either end |
| `is.hostname HOST` | one or more labels; a single trailing dot is accepted and ignored |
| `is.fqdn HOST` | at least two labels, and the last one contains a letter |
| `is.email EMAIL` | RFC 5322 dot-atom or quoted local part, then a hostname or a bracketed IP literal |
| `is.uri URI` | `scheme:` followed by printable ASCII with well-formed `%HH` escapes |
| `is.url URL` | `scheme://authority` with optional userinfo, port, path, query and fragment; IPv6 hosts are bracketed |
| `is.uuid UUID` | canonical `8-4-4-4-12`, bare 32 hex digits, `{...}` or `urn:uuid:`; hex may be upper case |
| `is.uuidv4 UUID` | a UUID whose version nibble is 4 and variant nibble is 8, 9, a or b |
| `is.port PORT` | decimal 0-65535, no leading zeros |
| `is.integer INT` | optional `+` or `-` and decimal digits; leading zeros are allowed |
| `is.int STRING [OUTVAR]` | decimal integer like `is.integer`; when OUTVAR is given it receives the normalized arithmetic value (no `+`, no leading zeros, `-0` becomes `0`) |
| `is.digit STRING...` | every STRING is not empty and holds only decimal digits `0-9` |
| `is.alpha STRING` | not empty, ASCII letters only |
| `is.alnum STRING` | not empty, ASCII letters and digits only |
| `is.hexdigits STRING` | not empty, hex digits only (`0-9`, `a-f`, `A-F`); no `0x` prefix and no even-length rule |
| `is.number NUMBER` | decimal with optional fraction and exponent (`-2.5E-2`, `.5`, `1.`); no `inf` or `nan` |
| `is.float TEXT` | `is.number`, or `inf`, `infinity` or `nan` with an optional sign, in any case; no hex floats, underscores or white space |
| `is.uinteger INT` | `is.integer` without a minus sign: not negative (`0`, `+7`) |
| `is.unumber NUMBER` | `is.number` without a minus sign: not negative (`2.5`, `1e-3`) |
| `is.udecimal TEXT` | digits, optionally `.` and digits (`5`, `0.25`, `3.000`); no sign, exponent, `inf`/`nan`, `.5` or `5.`: a seconds value for `sleep` and `read -t` |
| `is.hex HEX` | optional `0x`/`0X` and an even number of hex digits |
| `is.base64 TEXT` | RFC 4648 standard Base64, padding required |
| `is.base64url TEXT` | Base64url (`-` and `_`), padding optional; length mod 4 is not 1 |
| `is.bool TEXT` | `true/false`, `yes/no`, `on/off`, `1/0`, any case |
| `is.luhn TEXT` | Luhn check, 1-19 digits; spaces and hyphens are ignored |
| `is.creditcard NUMBER` | Luhn check, 13-19 digits; no issuer/prefix check |
| `is.path PATH` | a pathname as text: not empty, no component over 255 bytes (NAME_MAX); the file system is not consulted |

## Files

Each module named after a public function defines `__is_<name>` and the parser helpers it owns
(`lib/is/ipv4` holds `__is_isipv4`, `lib/is/hostname` holds `__is_isdomain`, `lib/is/uuid` holds
`__is_uuid_canonical`, and so on). Modules that share a parser import the owning module
(`is.fqdn` imports `is.hostname`, `is.uuidv4` imports `is.uuid`, `is.creditcard` imports `is.luhn`).

`_common` holds only the constants set once at load, prefixed `__IS_`: the ASCII sets used for
`atext`, printable characters, hex and Base64 alphabets. Nothing that changes between calls is kept
in a global; helpers work in prefixed locals and return results through status or a caller-named
variable (`__is_ipv6_side` in `is.ipv6`, `__is_uuid_canonical` in `is.uuid`). `__init__` imports
`_common` first, then every module. There are no per-shell variants.

## Decisions

- **No process and no regex.** `case`, `${s#pat}`, `${s%pat}`, `${#s}` and `$((...))` are enough for
  every grammar here. The sh implementation of `regex.match` starts `awk`, which would make a simple
  predicate cost as much as a few hundred calls.
- **Variable names use a direct case check.** `is.varname` runs throughout the loader and library
  hot paths. It checks each argument without calling `str.notmatch` or evaluating a generated pattern,
  keeping the check cheap and avoiding extra ksh93 emulated-local calls. The old `shlibs.isvarname`
  name lives in `lib/deprecated/shlibs/isvarname` and forwards here.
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
- **`number` and `float` are separate.** `is.number` is plain decimal text, the form most
  configuration values and JSON numbers take, so it rejects `inf` and `nan`. `is.float` adds those
  spellings for callers that must accept whatever a floating-point parser would (C99 `strtod`, Python
  `float()`). Python's other extras (underscores, surrounding white space, Unicode digits) and C's hex
  floats are left out on purpose: they are quirks of one implementation, not part of the text form.
- **Luhn and cards are separate.** `is.luhn` checks the checksum alone over 1-19 digits, so
  the published 11-digit test vector works. `is.creditcard` adds the 13-19 digit card range.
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

Tests: `test/unit/is` has one file per module with value, rejection, argument and `test_perf`
cases; `test/run.sh -v is` passes in each of the four shells. The `dash` target runs
`/bin/dash` against the portable defaults; all of them pass. The parsers were also
cross-checked against Python `ipaddress` and `uuid` on about 2,500 generated inputs in every shell
(random and boundary IPv4/IPv6/CIDR/netmasks, plus UUID variants). Measured costs range from about
8 us for `bool` and 15 us for `integer`/`label` to about 190 us for `ipv6`, 330 us for `email` and
430 us for the Luhn validators; budgets are set two or more times above the slowest shell.
