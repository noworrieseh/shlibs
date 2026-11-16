# lib/data/bytes: byte arrays

Binary data as **byte arrays**: `data.array.*` arrays (lib/data/array) whose elements are the numbers 0 to 255,
written in decimal without leading zeros. Shell variables cannot hold a NUL byte, so text strings
cannot carry binary data; a byte array can. Use them for file headers, keys, checksums, packed records:
everything is shell code, and costs a few microseconds a byte in bash and zsh, so this is not for bulk
data. Adapted from `bash_data.sh` (its `tb_*` functions), which was bash 4.3-only.

| function | meaning | files |
|---|---|---|
| `data.bytes.valid ARRAYVAR [OUTVAR]` | status 0 when ARRAYVAR is a byte array (an absent one is empty); OUTVAR gets the bytes as one space-separated string | default only: patterns and an element count |
| `data.bytes.fromhex HEX ARRAYVAR` | hex text (either case, white space ignored) to bytes; status 1 for bad hex | default only |
| `data.bytes.tohex ARRAYVAR [OUTVAR]` | bytes to lower-case hex | default only: a table of the 256 digit pairs |
| `data.bytes.fromstr STRING ARRAYVAR` | the bytes of STRING (C locale) | default `od` (one process); `.bash` (`.zsh`) `printf -v` per character |
| `data.bytes.tostr ARRAYVAR [OUTVAR]` | bytes to a string; status 1 if there is a 0 byte | default only, through `shlibs.printf` |
| `data.bytes.read FILE ARRAYVAR` | every byte of FILE, NULs included | default `od`; `.bash` (`.zsh`) `read -r -d ''` |
| `data.bytes.write ARRAYVAR [FILE]` | write the bytes, NULs included, to FILE or stdout | default only: the shell's own printf with a `\ooo` per byte |
| `data.bytes.xor A B OUT` | byte-wise exclusive or; status 1 when the lengths differ | default only |
| `data.bytes.eq A B` | equal; same-length arrays are compared in constant time (no early exit), for secrets | default only |
| `data.bytes.random COUNT ARRAYVAR` | COUNT bytes from `/dev/urandom` | default `od -N`; `.bash` `read -d '' -n`; zsh uses the default |
| `data.bytes.b64enc ARRAYVAR [OUTVAR]`, `data.bytes.b64dec TEXT ARRAYVAR` | Base64 (RFC 4648, `=` padding, no line breaks; decoding ignores white space and rejects anything else) | default only |
| `data.bytes.calcsize FORMAT [OUTVAR]` | the size FORMAT describes | default only |
| `data.bytes.pack FORMAT ARRAYVAR [VALUE...]` | values to bytes, like Python's `struct.pack` | default only |
| `data.bytes.unpack FORMAT ARRAYVAR OUTARRAY [OFFSET]` | bytes to values from OFFSET, like `struct.unpack_from` | default only |

`str.base64enc` and `str.base64dec` (lib/str) are the string forms of `b64enc` and `b64dec`.

Status: 0 ok; 1 as listed; 2 for a bad name, an argument count, or an input array that is not a byte
data.array. An output array is created, or replaced if it exists, and is left alone when the call fails.

## Formats (`calcsize`, `pack`, `unpack`)

Python's `struct` with standard sizes and no alignment. The first character may be `<` little-endian
(the default), `>` or `!` big-endian, `@` or `=` this machine's order (from `sys.arch.endian`, so a PowerPC Mac
is big-endian). Then items, each an optional count and a code, with white space allowed between them:

| code | bytes | value |
|---|---|---|
| `x` | 1 | pad byte; no value (`pack` writes 0, `unpack` skips) |
| `c` | 1 | a one-byte string |
| `?` | 1 | boolean: `pack` writes 0 for `0` or the empty string, else 1; `unpack` gives 1 or 0 |
| `b` `B` | 1 | int8, uint8 |
| `h` `H` | 2 | int16, uint16 |
| `i` `I`, `l` `L` | 4 | int32, uint32 |
| `q` `Q` | 8 | int64, uint64 (`Q` up to 18446744073709551615) |
| `s` | count | a string of that many bytes: the count is its length, not a repeat. `pack` cuts it or pads it with 0 bytes; `unpack` ends it at the first 0 byte |

`pack` checks every value against its type's range and the number of values against the format (status
2). Unlike Python, a `c` or `s` that `unpack` reads stops at a NUL, since a variable cannot hold one.

## How it is built

- **One representation inside.** Every function starts with `data.bytes.valid`, which turns the array into a
  string of numbers separated by single spaces with `data.array.join` (native in bash and zsh) and checks it
  with patterns: digits and single spaces only, no leading zeros, nothing above 255, and as many numbers
  as elements (an element holding a space would look like two). A checked string holds only digits and
  spaces, so `eval "set -- $list"` is safe, and puts the bytes into the function's positional
  parameters, POSIX sh's one list, in every shell (zsh included, which does not split `$list` itself).
  Results go back with `str.words`, which builds a native array in bash and zsh. That is why most
  modules need only a default file.
- **Per-shell files** exist only where bytes must be read from a string or a file: POSIX sh has no read
  that keeps NUL bytes and no way to get a byte's value without a subshell, so the defaults run `od`
  once per call, and bash and zsh read with `read -r -d ''` and `printf -v '%d' "'c"` (bash 3.2's negative
  values for bytes above 127 are corrected).
- **Writing** needs no variant: printing a printf format of `\ooo` escapes produces any byte, NUL
  included, in every shell. Storing into a variable goes through `shlibs.printf`.
- **64-bit values.** Shell arithmetic is signed 64-bit. `pack` checks ranges on the decimal strings and
  builds a `Q` above 2^63-1 as ten times the rest plus the last digit, which wraps to the same bits;
  `unpack` turns a negative `Q` into its unsigned value with `shlibs.printf '%u'`. zsh cannot read
  `-9223372036854775808` back as a number, so `pack` keeps that one value as the expression
  `(-9223372036854775807 - 1)` and `unpack` spells it out.
- **Tables** made when a file is sourced: the 256 hex pairs (`__data_bytes_tohex_N`) and the 64 Base64
  characters (`__data_bytes_b64_N`). Decoding Base64 finds a character's value from its position in the
  alphabet (the length of the text before it).

## Fixed from bash_data.sh

`tb_hex_to_file` wrote an empty file for bad hex (now `data.bytes.fromhex` fails first); `unpack` set `LANG=C`,
which does not help when `LC_ALL` is set, defined its helpers as global functions and leaked `_bytes` and
`_val`, gave `Q` values above 2^63-1 as negative numbers, and printed space-separated values (ambiguous
for strings with spaces; now an array).

Tests: `test/unit/bytes`.
