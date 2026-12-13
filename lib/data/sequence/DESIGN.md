<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/data/sequence: integer sequences

A sequence is a start, an end and a step: `data.sequence.new S 1 10 3` is 1 4 7 10. It is never built as
a list. `S` is one variable holding the three numbers, so a sequence of a billion numbers is as small as
one of three, and a number exists only while a loop is looking at it (a generator). Positive and negative
numbers, counting up or down. Cursors and `each` need no array, no process and no per-shell code.

## API

| function | meaning |
|---|---|
| `data.sequence.new SEQ START END [STEP]` | make SEQ; STEP defaults to 1 and is negative to count down. Both ends are included when STEP lands on them; a START already past END in the direction of STEP is an empty sequence (as `seq`). Calling it again on the same SEQ replaces it |
| `data.sequence.iter SEQ ITER` | start a cursor ITER over SEQ: `data.sequence.iter S it; while data.sequence.next it n; do ...; done`. Calling it again on the same ITER starts over |
| `data.sequence.next ITER VALVAR` | the next number into VALVAR, in the current shell, so the loop can set variables and `break`. Status 0 got one; 1 the sequence has run out (the cursor is dropped, VALVAR is left alone) |
| `data.sequence.iterfree ITER` | drop a cursor left behind by `break`; harmless when it is already gone |
| `data.sequence.each SEQ FUNC [ARG...]` | call `FUNC ARG... NUMBER` for each number in order, in the current shell; FUNC may be a public dotted name or any function or command. A non-zero status from FUNC stops the loop and is returned |

Nothing is printed: a sequence is data, not output, so there is no OUTVAR convention here.

Status: 0 ok; 1 only from `next` at the end of a sequence; 2 for the wrong number of arguments, a bad
variable name, a START, END or STEP that is not an integer or has more than 18 digits, a STEP of 0, a SEQ
that is not a sequence, ITER equal to SEQ (`iter`) or to VALVAR (`next`), an ITER that is not a cursor
(`next`), or a FUNC that is not a name of letters, digits, `_` and dots or is not a function or command
(`each`). `each` otherwise returns FUNC's own status, so a FUNC that must be told from a usage error
returns something other than 2 (as in `data.array.each` and `fs.file.each`).

## Files (naming rule: see AGENTS.md)

Every function is one default file; there are no `.bash` or `.zsh` variants. They are POSIX sh with
`local`, and use no array, `[[ ]]`, `printf -v` or `${s:i:n}`.

| file | |
|---|---|
| `new`, `iter`, `next`, `iterfree`, `each` | the public functions |
| `_int` | `__data_sequence_int VALUE OUTVAR`: VALUE as a canonical decimal integer (status 2 not an integer, 1 more than 18 digits) |
| `_split` | `__data_sequence_split NAME STARTVAR ENDVAR STEPVAR`: read a sequence back, refusing anything `new` would not have written |

Temporaries are `local`s with a prefix per file (`__dsw_` new, `__dsi_` iter, `__dsn_` next, `__dse_` each,
`__dss_` `_split`, `__dsq_` `_int`), so a caller's variable cannot collide with them. `each` takes
`__data_array_map_func` from `data.array.map` to turn a dotted public name into its function, as
`data.array.each` and `io.each` do.

## Representation

- **A sequence** is the text `START END STEP`: three canonical decimal integers (a minus sign only when
  negative, no leading zeros, `0` for zero and for `-0`) with STEP not 0. Treat it as opaque. `iter` and
  `each` read it through `_split`, which refuses a variable that is not exactly that, so a text edited by
  hand is status 2, never a surprise.
- **A cursor** is the text `NEXT END STEP`: the number to give next and the end and step of the sequence.
  `next` computes the number from the cursor's own text and writes the cursor back advanced by one step,
  so a walk costs the same at the first number and the billionth and stores nothing per element.
- **A cursor is a copy**, unlike `data.array.iter`, whose cursor is a name and a position and reads the
  array live. A sequence has no contents to change under a walk, so the copy costs nothing and gives the
  simpler rule: changing, replacing or unsetting SEQ never changes a walk that has started. `each` reads
  SEQ once, at the start, for the same reason.

## Decisions and limits

- **At most 18 digits.** The walk adds STEP to a number at each element, and the sum of two numbers of up
  to 18 digits (below 2*10^18) is far inside a signed 64-bit word (9.2*10^18), so bash, zsh and dash
  cannot overflow or wrap, and the loop needs no check for it. A number of 19 or more digits would make
  that depend on the values, so `new` refuses it (status 2, logged with `log.error`). Leading zeros do
  not count towards the 18. The cursor's NEXT can reach `END + STEP` (under 2*10^18) at the end of a walk,
  which is the case `test_the_largest_numbers_do_not_overflow` checks. Bigger ranges would need lib/m.
- **ksh93** computes in doubles, exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"):
  `each.ksh` and `next.ksh` keep the default for numbers of up to 15 digits (a walk stays below
  2*10^15) and step and compare longer ones exactly as decimal text, with m.fix's `__m_fix_sadd` and
  `__m_fix_scmp`.
- **The default STEP is always 1.** A count down needs a negative STEP, and `new S 5 1` is empty, as
  `seq 5 1` is. A STEP that is given but empty is refused, not read as the default (a test found `${4:-1}`
  doing that).
- **Leading zeros are decimal.** `08` is 8, not a bad octal number in bash's arithmetic, and `+5` is 5:
  `_int` strips them in one expansion (no loop, so no cost that grows with the number of zeros).
- **Digits are spelled out** (`[!0123456789]`), so no locale range can match another script's digits.
- **Status 2, not 1, for a value that is not an integer**, as GUIDE.md says (2 is an input that is not
  valid, 1 is "no result"). The one status 1 is `next` at the end of a sequence, which is what ends a
  `while` loop.
- **`next` refuses ITER equal to VALVAR** (status 2). The number would replace the cursor, and the walk
  would silently stop moving. `data.array.next` and `data.map.next` refuse the same thing for their
  result variables.
- **`next` checks only the characters of a cursor** (digits, spaces and `-`), which keeps it to one `case`
  on a hot path. A cursor edited by hand to other numbers has no defined result; `iter` is the only
  thing that should make one.
- **`each` does not go through a cursor.** It is the walk `next` does, with the three numbers in locals,
  so it costs one addition and one comparison an element on top of the call. Nested `each` on the same
  SEQ cannot meet, because every call has its own locals.
- **No `length`, `nth`, `contains`, `toarray`.** A sequence's length is arithmetic on three numbers, but
  two behaviours (an empty sequence, a step that does not land on END) make a one-line answer wrong
  often enough that the function belongs in the library with its tests, not in callers. It is not
  written because nothing needs it yet. `data.array.*` over `data.sequence.each` builds an array.

## Performance

Measured with `test/run.sh -v -j 1 data.sequence` (bash 5.3, bash 3.2, zsh 5.9, dash), per call, no process:

| call | dash | others | budget |
|---|---|---|---|
| `new` | 33 us | 62 to 79 us | 500 us |
| `iter` | 53 us | 89 to 114 us | 500 us |
| `iter` + `iterfree` | 56 us | 104 to 135 us | 1000 us |
| `next` | 32 us | 56 to 68 us | 500 us |
| `each` over 10 numbers, `true` as FUNC | 89 us | 126 to 172 us | 1000 us |

That is 9 to 17 us a number for `each` and 30 to 70 us for a `next` loop. `iter` costs more than `next`
because it reads the sequence back through `_split` and so checks three numbers; `next` trusts its own cursor.
A budget is about 4 times the slowest figure, so a fork per number (about 750 us) fails it.

## Tests

`test/unit/data/sequence/*.test.sh`, one file per public function, all shells (`_helpers.sh` has `walk`,
which turns a sequence into the text of the numbers it yields, so a test states a sequence by what it
gives and not by the text `new` keeps it in). They cover counting up, down and across zero, an empty
sequence and a step that overshoots END, leading zeros, `+` and `-0`, the 18-digit limits (the largest
numbers do not wrap, 19 digits are refused), every kind of value that is not an integer (nothing in it is
executed), a step of 0 and an empty step, a SEQ that is not a sequence (unset, text, two or four numbers,
a leading zero, an array, a map), cursors that are copies, restart, independence and nesting, `break` and
`iterfree`, ITER equal to SEQ or VALVAR, text that is not a cursor, `each`'s ARG order, stop status,
dotted name, current-shell execution, nested walks, SEQ replaced or unset during the walk, a
billion-number sequence stopped early (it must not be built), awkward ARGs, and no variable left behind
(`assert_no_vars`). `ksh_arrays` in zsh is tested for `each`, and skipped elsewhere. Every file has a
`test_perf`.
