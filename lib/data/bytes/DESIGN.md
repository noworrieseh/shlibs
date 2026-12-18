<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data/bytes: byte arrays

Binary data as **byte arrays**: `data.array.*` arrays (lib/data/array) whose elements are the numbers 0 to 255,
written in decimal without leading zeros. Shell variables cannot hold a NUL byte, so text strings
cannot carry binary data; a byte array can. Use them for file headers, keys, checksums, packed records:
everything is shell code, and costs a few microseconds a byte in bash and zsh, so this is not for bulk
data. Adapted from `bash_data.sh` (its `tb_*` functions), which was bash 4.3-only.

| function | meaning | files |
|---|---|---|
| `data.bytes.valid ARRAYVAR [OUTVAR]` | status 0 when ARRAYVAR is a byte array (an empty one is; a name that is not an array is status 2); OUTVAR gets the bytes as one space-separated string | `valid.bash`: one join and one case and one arithmetic command over the whole array (below); `valid.zsh`: one `${A:#PATTERN}` expansion |
| `data.bytes.fromhex HEX ARRAYVAR` | hex text (either case, white space ignored) to bytes; status 1 for bad hex, ARRAYVAR left alone | `fromhex.bash` (bash 3.2 to 5.x): sixteen digits (one 64-bit number) per step, over 256-digit pieces; `fromhex.zsh`: the same with two 8-digit halves (zsh refuses a number above 2^63); the default for sh |
| `data.bytes.tohex ARRAYVAR [OUTVAR]` | bytes to lower-case hex | `tohex.bash`, `tohex.zsh`: one printf over the whole array; the default: a table of the 256 digit pairs |
| `data.bytes.fromstr STRING ARRAYVAR` | the bytes of STRING (C locale) | default `od` (one process); `.bash` `printf -v` per character (`__data_bytes_codes`); `.zsh` one printf over all the characters |
| `data.bytes.tostr ARRAYVAR [OUTVAR]` | bytes to a string; status 1 if there is a 0 byte | default only, through `shlibs.printf` |
| `data.bytes.read FILE ARRAYVAR` | every byte of FILE, NULs included | default `od`; `.bash` `read -r -d ''`, each piece through `__data_bytes_codes`; `.zsh` the whole file with `zsh/mapfile`, then `fromstr` |
| `data.bytes.write ARRAYVAR [FILE]` | write the bytes, NULs included, to FILE or stdout | `write.bash`, `write.zsh`: one printf makes `\\xHH` escapes of the whole array, one `printf '%b'` writes them; the default: the shell's own printf with a `\\ooo` per byte |
| `data.bytes.xor A B OUT` | byte-wise exclusive or; status 1 when the lengths differ | default only |
| `data.bytes.eq A B` | equal; same-length arrays are compared in constant time (no early exit), for secrets | `eq.bash` (`eq.zsh` sources it): `valid` on each array, then `eq_fast`; the default: positional parameters |
| `data.bytes.eq_fast A B` | `eq` without the checks, for arrays the caller's own code made (status 0 or 1; an element that is not a number is evaluated as arithmetic, which can run a command) | `eq_fast.bash`: namerefs (bash 4.3+) or one copy (3.2); `eq_fast.zsh`: copies; the default is `eq` (sh has no unchecked way to read an array) |
| `data.bytes.random COUNT ARRAYVAR` | COUNT bytes from `/dev/urandom` | default `od -N`; `.bash` `read -d '' -n`, then `__data_bytes_codes`; `.zsh` `sysread`, then `fromstr` |
| `data.bytes.b64enc ARRAYVAR [OUTVAR]`, `data.bytes.b64dec TEXT ARRAYVAR` | Base64 (RFC 4648, `=` padding, no line breaks; decoding ignores white space and rejects anything else) | default only |
| `data.bytes.calcsize FORMAT [OUTVAR]` | the size FORMAT describes | default only |
| `data.bytes.pack FORMAT ARRAYVAR [VALUE...]` | values to bytes, like Python's `struct.pack` | default only |
| `data.bytes.unpack FORMAT ARRAYVAR OUTARRAY [OFFSET]` | bytes to values from OFFSET, like `struct.unpack_from` | default only |
| `data.bytes.fromwords WIDTH OUTVAR [ENDIAN] WORD...` | decimal words to bytes (WIDTH 4 or 8; ENDIAN `be` default or `le`) | `fromwords.bash` (nameref, bash 4.3+), `fromwords.zsh`, default (`str.words`) |

`str.base64enc` and `str.base64dec` (lib/str) are the string forms of `b64enc` and `b64dec`.

Status: 0 ok; 1 as listed; 2 for a bad name, an argument count, or an input array that is not a byte
data.array, or an output array that is not a data.array (declare it first with `data.array.local`). An output array is replaced, and is left alone when the call fails.

## Formats (`calcsize`, `pack`, `unpack`)

The FORMAT parser and the checked one-printf conversion are shared internals in `_common`
(`_common.bash`, `_common.zsh`); they are not public functions.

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
| `q` `Q` | 8 | i64, u64 (`Q` up to 18446744073709551615) |
| `s` | count | a string of that many bytes: the count is its length, not a repeat. `pack` cuts it or pads it with 0 bytes; `unpack` ends it at the first 0 byte |

`pack` checks every value against its type's range and the number of values against the format (status
2). Unlike Python, a `c` or `s` that `unpack` reads stops at a NUL, since a variable cannot hold one.

`fromwords` is the words-to-bytes counterpart used where the caller already has words: WIDTH is bytes per
word, ENDIAN is `be` (default) or `le`, and every WORD is a decimal integer from -2^63 to
18446744073709551615, used
modulo 2^(8*WIDTH) (a negative 64-bit word gives its two's-complement bytes). The output array is written
only after every word validates, so a failed call leaves it alone. On Apple silicon, eight 32-bit words
cost about 0.9 ms (bash), 0.7 ms (zsh), 1.7 ms (bash 3.2) and 2.1 ms (sh), including the test's reset.
This is the shared serialization for one-off outputs such as a hash digest; a per-block hot path like
GCM's ciphertext still appends its bytes inline rather than calling a function per block.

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
- **64-bit values.** Shell arithmetic is signed 64-bit. `pack` checks ranges with `m.fix.isvalid` and
  takes the value from `m.fix.toword` (a `Q` above 2^63-1 wraps to the same bits); -2^63 is read as
  a bare arithmetic name, which is the form every shell's word uses. `unpack` turns a negative `Q`
  into its unsigned value with `m.fix.fromword`. lib/m/DESIGN.md "m.fix: words" has the shell
  differences these handle. Words become bytes and bytes words in one place, `_word`
  (`__data_bytes_wtob`, `__data_bytes_btow`, shared by `pack`, `unpack` and `fromwords`): ksh93's
  arithmetic is exact only below 2^53, so `_word.ksh` cuts a word of more than 15 digits from its
  hex (`m.fix.tohex i64`) and reads 8 bytes back as hex (`m.fix.toword i64 0x...`).
- **ksh93** reads bytes as POSIX sh does (`od`, one process per call): it has the defaults of
  `fromstr`, `read` and `random`, and their budgets.
- **Tables** made when a file is sourced: the 256 hex pairs (`__data_bytes_tohex_N`) and the 64 Base64
  characters (`__data_bytes_b64_N`). Decoding Base64 finds a character's value from its position in the
  alphabet (the length of the text before it).

## bash and zsh files

The crypto, x509 and tls code uses these functions for its bytes (they were its own helpers, in
`crypto.util`), so `fromhex`, `tohex`, `write`, `read`, `random`, `fromstr` and `eq` have bash and zsh
files that work on the whole array at once instead of byte by byte, and `eq` has an unchecked form,
`eq_fast`, for hot paths.

- **Characters to byte values in bash: `__data_bytes_codes STR ARRAY`** (`_common.bash`). One
  `printf -v '%d' "'c"` per character in the C locale, bash 3.2's negative values for bytes above 127
  corrected, the string cut into pieces of 256 first (`${s:i:1}` far into a long string costs its
  length), the values in a local array appended to ARRAY once. It replaced four copies of the loop
  (`fromstr.bash`, `read.bash`, `random.bash`, `net.tcp.recv.bash`); `io.fd.readwords.bash` uses it too.
  The three that built a string (`fromstr`, `random` and `recv`) grew with the square of the size.

- **Checking without a loop.** `valid.bash` joins the elements with `|` in one expansion
  (`"${A[*]}"`), and one case rejects anything but digits and `|`, an empty element, a leading zero
  and a number of four digits; the elements are then a safe arithmetic expression, and or-ed together
  they are below 256 exactly when every one is. An element holding a `|` would pass as two numbers,
  so a second join, with spaces, must not contain one. `valid.zsh` needs one expansion,
  `${A:#(0|[1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])}`, which keeps the elements that are not
  bytes. `tohex` and `write` check while formatting (`__data_bytes_valid_fmt`): in bash the case only
  rejects other characters, empty elements and leading zeros, and the printf does the rest (it fails on
  what is not a number, and makes more than 2 or 4 characters of a number outside 0-255).
  The helper lives in `_common`, not in `valid`: it is shared by `tohex` and `write`, and the bash and
  zsh versions differ.
- **What the check costs**, against the crypto helpers they replace, which did not check (Apple
  silicon, bash 5.3, zsh 5.9; per call):

  | | bash: before / now | zsh: before / now |
  |---|---|---|
  | `eq`, 16 bytes | 93 us / 134 us | 63 us / 78 us |
  | `eq_fast`, 16 bytes (no checks) | 93 us / 58 us | 63 us / 37 us |
  | `tohex`, 16 bytes / 16 KB | 47 us / 87 us, 7.8 ms / 11.3 ms | 37 us / 59 us, 2.7 ms / 4.8 ms |
  | `write`, 16 bytes / 16 KB | 76 us / 96 us, 9.1 ms / 12.0 ms | 51 us / 67 us, 3.8 ms / 5.6 ms |
  | `read`, 16 KB | 101 ms / 101 ms | 6.7 ms / 6.8 ms |
  | `random`, 32 bytes | 307 us / 369 us | 82 us / 94 us |
  | `valid`, 16 KB | - / 7.6 ms | - / 2.3 ms |

  The TLS, GCM and x509 code calls `eq_fast` on the arrays it has made itself. In the TLS code these
  are a few calls per handshake and one `eq_fast` and one `write` per record, next to
  milliseconds of AES-GCM. The general functions gained more: `read.bash` built a string and split it
  at the end (16 KB took 2.5 s), and zsh ran `od` for `random`.

## Fixed from bash_data.sh

`tb_hex_to_file` wrote an empty file for bad hex (now `data.bytes.fromhex` fails first); `unpack` set `LANG=C`,
which does not help when `LC_ALL` is set, defined its helpers as global functions and leaked `_bytes` and
`_val`, gave `Q` values above 2^63-1 as negative numbers, and printed space-separated values (ambiguous
for strings with spaces; now an array).

Tests: `test/unit/data/bytes`, one file per function, all shells. The `dash` target runs `/bin/dash`
against the default files (the `od`-based ones for string, file and random bytes) and all of them pass.

**Tool access:** `read`, `fromstr` and `random` use `ext.bytes.dump` and `ext.bytes.random` for their portable default (lib/ext/DESIGN.md).
