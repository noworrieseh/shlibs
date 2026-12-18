<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/regex: regular expressions in every shell

One regex API for all shells, so `cmd.grep` and other libraries need not care which shell runs them.
Each shell uses what it has built in; where it has nothing, a default file does the work.

| function | meaning | default (sh) | `.bash`, `.zsh`, `.ksh` |
|---|---|---|---|
| `regex.match [-i] STRING ERE [MATCHVAR]` | status 0 when STRING contains a match of the POSIX ERE (leftmost, longest; not anchored), 1 when not; `-i` ignores case; MATCHVAR gets the matched text | awk `match()`, STRING and ERE passed through `ENVIRON` so awk does not read escapes in them; `-i` lower-cases both | `[[ =~ ]]`, nocasematch for `-i`; zsh with `emulate -L zsh -o bashrematch -o ksharrays`; ksh93 `[[ =~ ]]` and `.sh.match`, and for `-i` the pattern `~(Ei:ERE)` in `${s/.../}` |
| `regex.escape STRING [OUTVAR]` | STRING as an ERE matching exactly that text: a backslash before each of `\ . [ ] ( ) * + ? { } \| ^ $` | one file for every shell, a loop with `${s#?}` | |
| `regex.frombre BRE [OUTVAR]` | a POSIX BRE as the equivalent ERE: `\( \) \{ \}` become `( ) { }`; `( ) { } \| + ?` become literal; a leading `*` is literal; `^` and `$` anchor only at the ends; bracket expressions copied; GNU `\| \+ \?` become `\| + ?` | one file for every shell | |

Status 0 / 1 as above; 2 for an ERE that does not compile, a BRE using what an ERE cannot say (back
references `\1`-`\9`, the GNU escapes `\< \> \b \B \w \W \s \S`), wrong arguments or a bad OUTVAR.

## Decisions

- **zsh and bad patterns.** zsh's `=~` returns 1, not 2, for a pattern that does not compile. On a 1,
  match.zsh checks the pattern once more with stderr sent to a scratch file (`zf_rm` removes it); a
  message there means status 2. Patterns found valid are cached in `__regex_match_ok`, so the check
  costs once per pattern.
- **ksh93 and bad patterns.** ksh's `=~` also returns 1, silently, for a pattern that does not
  compile. On a 1, match.ksh asks the awk default (`ext.text.match ERE ''`) once per pattern whether
  it compiles, with the same `__regex_match_ok` cache (an associative array). `str.regex` and
  `str.rematch` (lib/str) ask `regex.match` the same question. ksh's `.sh.match` leaves out trailing
  groups that did not take part, so `str.rematch` counts the groups in the ERE itself (each `(` not
  escaped, not in brackets, not `(?`) and fills the missing ones with empty strings.
- **The awk default is a stopgap.** POSIX sh has no regex matching, so sh runs one awk process per
  call; this is the one place POSIX sh is the only limitation (see lib/cmd/DESIGN.md). A matcher written
  in sh code (a backtracking or Thompson-NFA ERE engine) is planned to replace it.
- **ERE is the one dialect.** Everything is matched as an ERE; other dialects are translated
  (`regex.frombre`) rather than matched by a second engine.

Tests: `test/unit/regex`. The `dash` target runs `/bin/dash` against the awk-based default and all of
them pass.
