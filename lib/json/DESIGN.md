<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/json: JSON documents

Read JSON text into a document, get, set and delete values inside it by a jq-like path, and write it
back as JSON, compact or pretty-printed. Objects, arrays, strings, numbers, booleans and null, nested
to any depth, in every shell, with no subshell and no external program.

```sh
. "$HOME/Projects/shlibs/shlibs"
shlibs.import json

json.read cfg settings.json                  # or: json.parse cfg "$text"
json.value cfg '.servers[0].host' host        # the text of a string, number, boolean or null
json.get cfg .servers srv                     # srv is a json var: a reference into cfg
json.length srv . n; json.value srv '[0].port' port
json.set cfg '.servers[0].port' 8443          # VALUE is JSON text ...
json.set -s cfg '.owner' "$USER"              # ... or, with -s, a plain string
json.set cfg '.tags[]' '"new"'                # [] appends
json.delete cfg .legacy
json.write -p cfg settings.json               # pretty: 2 spaces per level
json.free cfg
```

Quote paths: `[0]` is a glob pattern, and zsh fails on a pattern that matches no file.

## API

`NAME` is a document. `OUTVAR` is the name of a variable to assign; without it the result is printed
with a newline. `PATH` is described below.

| function | meaning |
|---|---|
| `json.new NAME [object\|array]` | NAME becomes an empty document whose root is `{}` (the default) or `[]`. A document NAME is emptied first |
| `json.parse NAME TEXT` | NAME becomes the document TEXT: made if it does not exist, replaced (once TEXT has been read) if it does |
| `json.read NAME FILE` | the same with the text of FILE (`-` for standard input) |
| `json.dump [OPTIONS] NAME [PATH] [OUTVAR]` | the document, or the value at PATH (default `.`), as JSON text. Give PATH to give OUTVAR |
| `json.write [OPTIONS] NAME FILE` | the document as JSON text into FILE (`-` for standard output), with a newline at the end |
| `json.get NAME PATH [OUTVAR]` | OUTVAR becomes a json var: a **reference** (below) to the value at PATH, whatever its type. Without OUTVAR the value is printed as `json.dump` prints it (compact JSON, a string quoted), to show it |
| `json.value NAME [PATH] [OUTVAR]` | the text of the value at PATH (default `.`): a string decoded, a number as written, `true` `false` `null`. An object or array into OUTVAR is status 2; without OUTVAR it is printed as `json.dump` prints it. Give PATH to give OUTVAR |
| `json.copy SRC DST` | DST becomes a deep, independent copy of the document or reference SRC |
| `json.set [-s] NAME PATH VALUE` | store VALUE, JSON text of any value (`'"text"'`, `42`, `'{"a":[1]}'`); `-s` (`--string`): VALUE is a plain string. Missing containers on the way are made |
| `json.delete NAME PATH` | remove an object key (the other keys keep their order) or an array element (the later ones move down) |
| `json.has NAME PATH` | status 0 when PATH exists (a null included) |
| `json.type NAME PATH [OUTVAR]` | `object` `array` `string` `number` `boolean` `null` |
| `json.keys NAME PATH [ARRAY]` | an object's keys in order (an array's indexes) into the `data.array` ARRAY (which must exist; replaced), or printed one per line |
| `json.length NAME PATH [OUTVAR]` | the number of keys or elements, a string's characters (`${#s}`, in the current locale), 0 for null; status 2 for a number or boolean |
| `json.isdoc [-m] NAME [DOCVAR]` | status 0 when NAME is a document or a valid reference, 1 when not (another variable, nothing, a stale reference), 2 for a bad name. DOCVAR gets the document whose data NAME uses (NAME itself, or the document a reference points into). Silent, unless `-m`: then a failure is logged (`log.error`) and kept for `json.lasterror`. Every `json.*` function that takes a document starts with it (`json.isdoc -m "$1" S || return 2`): the check has one implementation, the public one |
| `json.lasterror [OUTVAR]` | the message of the last failure that logged one (printed without OUTVAR); status 2 for a bad OUTVAR |
| `json.free NAME` | remove the document and everything in it; for a reference, only the reference |

Writer options (`json.dump`, `json.write`): `-p` / `--pretty` (2 spaces per level), `-i N` / `--indent N` /
`--indent=N` (N spaces, 0 to 16; 0 is compact), `--tab`. Without one the text is compact, with no white
space at all (`{"a":[1,2]}`, as `jq -c`). Pretty output is the same, byte for byte, as Python's
`json.dumps(v, indent=2, ensure_ascii=False)`: one value per line, `": "` after a key, `{}` and `[]` for
empty containers.

Status, as in the rest of shlibs: 0 ok; 1 not there (a path that does not exist, a file that cannot
be read or written), with OUTVAR emptied; 2 bad arguments: a bad option, path, document name or
OUTVAR, invalid JSON, a key or index on a value that has none (in `json.set`). A message says what went wrong; nothing is changed when a call fails.

Messages go through `log.error` (lib/log), as GUIDE.md asks: `ERROR __json_decode: invalid JSON:
expected a value at: ,3]` on stderr by default, routed or silenced by `SHLIBS_LOG` (`SHLIBS_LOG=off`,
`json=off`). The caller named is the function that found the problem, often an internal one
(`__json_walk`, `__json_decode`); under the sh target there is no caller. Each message is also kept,
without the level and caller, in `__json_err`, which `json.lasterror [OUTVAR]` gives: code that
handles a failure itself reads it there (net.http.requests.json makes it the response's `error`). It is
the last failure's, and a success does not clear it.

### Paths

jq-like: `.` (or the empty string) is the root; `.name` an object key (any characters but `.` and `[`);
`["any key"]` or `.["any key"]` a key written as a JSON string, for keys with `.`, `[`, `]`, quotes or
anything else (`\u` escapes work there too); `[N]` an array index from 0, `[-N]` counted from the end;
`[]` the position after the last element, for `json.set` only. Segments follow each other:
`.users[0].name`, `.["a.b"][-1]`, `[2][0]`.

`json.get`, `has`, `type`, `keys`, `length`, `dump` and `delete` find a path or return 1: a missing key,
an index out of range, or a key or index on a value that is not an object or array. `json.set` makes
what is missing: an object for a key, an array for an index (a null in the way is replaced the same
way); a new key goes after the object's other keys; an index past the end pads the array with
nulls (as jq's `setpath`). A key or index on a string, number or boolean, or a negative index past
the start, is an error (status 2). The path is read in full before anything is made, so a bad path
changes nothing.

### References

`json.get D .servers srv` does not copy the value and does not turn it into text: `srv` becomes a
json var, a reference to that **slot** of D (its parent and key or index), sharing D's storage. Every
`json.*` function takes it, with `.` meaning the slot itself, so reads see what is in the slot now
and changes made through it are changes to D: `json.set srv '[0].port' 80`, and `json.set srv . 13`
replaces the value. `json.value srv` reads a scalar's text, `json.copy srv S` makes an independent
copy, `json.dump D .servers` gives JSON text. `srv`'s own value is emptied.

- Assigning to an OUTVAR that is a reference (`json.get` or `json.value` into it, `json.parse`,
  `json.read`, `json.new`, `json.copy` onto it) drops the reference, never what it pointed to;
  `json.free srv` drops it too. An OUTVAR that is a document of its own is refused (status 2), so a
  document is never lost by an assignment.
- A reference is valid while its slot is there. Once its key is deleted, its index is past the end,
  the object or array holding it is deleted or replaced, or its document freed, every function
  refuses it as stale (status 2): each call checks the owner and reads the slot (`__json_root`).
  Container ids are never reused while a document lives (`json.parse` and `json.new` on an existing
  document keep its counter), so a reference cannot silently land in a newer container. Gaps: a
  reference to an array element follows the index, not the element (after deleting an element
  before it, it names the next one); and after `json.free D` and a new document D, ids start again,
  so an old reference may point into the second D. Free references with their document.
- References are global variables, like documents: a `local` OUTVAR does not make them local.

### What is kept

- **Strings** are decoded: `\uXXXX` becomes UTF-8, a surrogate pair one character, a lone surrogate
  U+FFFD (as jq). `\u0000` is refused (status 2): a shell variable cannot hold a NUL byte. The writer
  escapes `"`, `\` and every control character (`\n` `\t` `\r` `\b` `\f`, the others as `\u00XX`) and
  leaves other text, UTF-8 included, as it is.
- **Numbers** are kept as written (`1.50`, `1E+2`, `12345678901234567890`): the shell has no floating
  point, and the text is what a script wants to pass on. They are checked against the JSON grammar.
- **Object keys** keep their order. A repeated key keeps its first place and its last value (as
  Python and jq).
- **Parsing is strict** (RFC 8259): no trailing commas, comments, single quotes, `NaN`, leading zeros
  or `+`, raw control characters in strings. Any value may be the root (`42`, `"x"`, `null`).

## Representation

A document NAME is a set of global variables named after it, like an emulated `data.map`:
`NAME__jo` the owner, the document whose storage NAME uses (its presence is what makes NAME a
document): NAME itself, or for a reference the document it points into. A document of its own also
has `NAME__jr`, the encoded root value, and `NAME__jn`, the next container id; a reference has
`NAME__jp` and `NAME__jk`, its slot's parent (an encoded container, empty for the owner's root) and
key or index. The containers are kept by
`lib/json/_store` under the owner's name. Internal functions take the storage name (S, the owner)
and, where the root is read or written, the document name.

An **encoded value** is one string with its type in the first character:

| | |
|---|---|
| `s<text>` | string (the decoded text) |
| `n<text>` | number, as written |
| `t` `f` `z` | true, false, null |
| `o<ID>` `a<ID>` | object, array: container ID |

A **slot** is a parent container (an encoded value, empty for the root) and a key or index: what
`__json_walk` finds and `__json_put` stores into.

### Storage (`_store`, `_store.zsh`)

The rest of the library reaches containers only through the `__json_s_*` functions (listed at the top
of `_store`), because the best layout differs by shell:

| file | shells | layout |
|---|---|---|
| `_store` | bash (3.2 to 5.x), sh | one variable per container: `NAME__j<ID>`, a `data.map` for an object (with `NAME__k<ID>`, a `data.array` of its keys in order) or a `data.array` for an array |
| `_store.zsh` | zsh | one `data.map` for the whole document, `NAME__js`, with keys `ID#` (the count), `ID:I` (key I of an object), `ID.KEY` (a value), `ID[I` (an element) |

Why two:

- The portable map emulation (bash 3.2 to 4.2, sh) scans a map's whole key table on each access:
  measured 0.3 ms per get or set at 50 keys and 13 ms at 500 in bash 3.2 (3000 keys timed out). One
  map per document was unusable there; one small map per object is fast. bash 5's native maps were
  also slower when large (33 us at 50 keys, 312 us at 3000).
- zsh slows *every function call* with the number of variables in the shell: an empty function took
  8 us with a few hundred, 34 us with 10000 arrays, and each `data.*` call went from 36 to 154 us.
  One variable per container made writing a 140 KB document take 4.6 s in zsh against 1.6 s in bash;
  with one map per document it takes 1.4 s, and zsh's native map stays at 18 us per access with
  thousands of keys.

**The empty key.** `data.map` cannot store an empty key, and JSON allows it, so `_store` stores an
object key under a one-to-one escaped form: the empty key as `%`, and a key that starts with `%` with
one more `%` in front. The form is never decoded (keys are listed from the key array, which holds
them as they are). Other keys pass with one `case` test. (The map emulation used to break on keys
holding the bytes 0x1E or 0x1F too, and `_store` escaped those; `data.map` handles them itself now.)
`_store.zsh` needs none of this: its map keys are `ID.KEY`, never empty.

## Files

| file | what |
|---|---|
| `__init__` | imports every module |
| `new` `parse` `read` `dump` `write` `get` `value` `set` `delete` `has` `type` `keys` `length` `copy` `isdoc` `lasterror` `free` | the public functions, one file each, for every shell; the others call `json.isdoc` for the document check |
| `_common` | constants; documents and references (`__json_root`, `__json_isref`, `__json_unbind`, `__json_mkref`, `__json_create`); containers (`__json_alloc`, `__json_release`: free a subtree, `__json_copytree`, `__json_put`); string decoding (`__json_str`, `__json_utf8`) and escaping (`__json_quote`) |
| `_store`, `_store.zsh` | containers (above) |
| `_parse` | the reader, `__json_decode`, and `__json_load` (parse into a document, keeping the old content until it succeeds) |
| `_refill`, `_refill.bash`, `_refill.zsh` | the reader's input window (below) |
| `_dump` | the writer, `__json_encode`, and the writer's options, `__json_fmtopts` |
| `_walk` | paths: `__json_walk` |

Internal functions are named so as not to collide with the public ones (`json.free` is `__json_free`,
so freeing a subtree is `__json_release`; the reader and writer are `__json_decode` and `__json_encode`).

## The reader

One function, no recursion: a stack of the open containers (their encoded values, innermost first,
each followed by a space) and a mode for what may come next (`v` a value, `v0` a value or `]`, `a` a
comma or closing bracket, `k` a key, `k0` a key or `}`, `c` the colon). A value is placed in its
parent as soon as it starts (a container before its contents), so all the containers made so far
hang from the first value, and on an error freeing that one value frees them all; the document is
left as it was.

It runs in the C locale (`local LC_ALL=C`, 16 us): bytes are what the window and the patterns need,
and UTF-8 passes through untouched. A string with no backslash is taken with three expansions in the
reader itself; one with escapes goes through `__json_str`.

### The input window

Every expansion of a shell variable copies its value: `case $rest in ...`, `${rest#?}`, even
`[ -n "$buf" ]`. Measured on 140 KB in bash 5: `[ -n "$big" ]` 0.8 ms, `${big:0:1024}` 0.2 ms;
on a 4.5 KB string, `${s#?}` 18 us. A reader that kept the whole remaining text in one variable spent
its time copying it: 40 s for a 140 KB document in bash 5. So the reader works on a window:

- **bash, zsh** (`_refill.bash`): the window holds 128 to 640 characters, refilled with 512 from a
  middle buffer of 8192, itself refilled from the rest of the text. Each token copies a few hundred
  bytes and each refill a few KB. One level of 2048 was 1.7 times slower; testing the buffer instead
  of a flag (`MOREVAR`) on each token made it quadratic.
- **sh** (`_refill`): POSIX has no `${x:OFFSET:LENGTH}`, and the pattern ways of cutting a head off a
  long string cost more than they save (in bash 3.2's POSIX mode, `${x#$q}` with q 1024 `?`s took
  3.4 ms on 140 KB, and `${x%"$tail"}` 0.9 s). Instead the first refill splits the whole text at its
  commas, once, by field splitting (`IFS=,`, globbing off with `shell.option.enable noglob`) into a
  scratch `data.array` (`NAME__jtmp`, removed at the end), and each refill joins the next pieces back
  with their commas until the window holds 512 characters. A space is added to the text first, so a
  comma at its very end is not lost. A 20 KB document went from 7.2 s to 0.7 s. A long stretch with
  no comma (a long string, `[[[[...]]]]`) is one piece, read whole.

Only a string or a number can run past the end of the window (the window keeps at least 128
characters while there is more text); both read on when they do (`__json_str` returns 1 for "not
finished", and is told when there is no more text).

## The writer

Also one function, no recursion: a stack of frames `KIND,ID,INDEX,COUNT`. The text is built in a part
of a few hundred bytes, added to a middle part every 256 bytes, which is added to the result every
8 KB, so each append copies a short string. Keys and strings go through `__json_quote` only when they
hold `"`, `\` or a control character (one `case` test). Also in the C locale: in a UTF-8 locale
`[[:cntrl:]]` would match the C1 controls U+0080 to U+009F, and their first byte would be escaped.

## Performance

Measured on the owner's Mac (M-series, macOS) with `test/run.sh -v -j 1 json`, microseconds per call
on small documents (the unit tests' fixtures):

| call | bash 5.3 | zsh 5.9 | bash 3.2 | sh |
|---|---|---|---|---|
| `json.value D .o.x.y v` (three keys) | 290 | 206 | 384 | 367 |
| `json.value D '.l[1]' v` | 262 | 167 | | 272 |
| `json.type D .z v` | 170 | 110 | 191 | |
| `json.set D .o.x 5` | 405 | 259 | 490 | |
| `json.parse` of a 60-byte object | 1680 | 1893 | 2253 | |
| `json.dump` of a 60-byte object | 1135 | 870 | 1451 | 1411 |
| `json.copy` of a 50-byte document (4 containers) | 2711 | 2505 | 3431 | 3714 |

A 140 KB document (1000 objects of 7 keys, from Python's `json.dumps`), in seconds:

| | bash 5.3 | zsh 5.9 | bash 3.2 |
|---|---|---|---|
| parse | 2.1 (2.3) | 2.2 (3.1) | 5.4 (5.0) |
| dump, compact or pretty | 1.1 (1.6) | 0.9 (1.4) | 3.7 (4.4) |

The figures in brackets are from before `_store` used the unchecked `data.map.get_fast`/`set_fast`
and `data.array.get_fast`/`set_fast` (every name the store passes is one it made). Writing gained
the most, since it is almost all store reads; bash 3.2 gains only on arrays (its maps are the
emulation, where the `_fast` functions are the checked ones), and its parse figures differ within
noise. A 20 KB document, before that change: parse 0.34 s (bash 5), 0.40 s (zsh), 0.51 s (bash 3.2),
0.69 s (sh); dump 0.25 to 0.43 s.

Where the time goes: about half is the reader's own expansions (with the `data.*` calls stubbed out, a
20 KB parse still took 228 ms of 340 in bash 5), the rest the store's `data.*` calls: 10 to 15 us each
in bash 5 and zsh with the `_fast` functions, 30 to 45 us with the checked ones. The writer is almost
all store calls (5 ms of 250 without them).

## Decisions

- **A named document, not a value passed around.** A JSON value cannot live in one shell variable
  without being re-parsed at every access, so a document is a set of variables named after NAME, as
  an emulated map is. It is global, like `data.map.global`: there is no `json.local` (a document is
  many variables, which one `local` cannot cover), so free it with `json.free`.
- **`json.set` takes JSON text**, so one function sets any type and whole subtrees; `-s` covers the
  common case of a string from a variable without quoting it.
- **`json.get` always gives a json var, `json.value` gives text.** One kind of result per function,
  so a script does not have to check a value's type to know what it got. Text of an object would
  have to be parsed again to be used, and changes made to it would be lost; JSON text is
  `json.dump`'s (a variable or stdout) and `json.write`'s (a file).
- **Numbers as text**: no conversion, no loss.
- **jq paths**: what people know. `[]` for appending is borrowed from jq's `.a[]` (which iterates
  there); it is only accepted where it means "after the end".
- **Errors leave everything as it was**: `json.set` parses VALUE before it walks the path, and the
  walk checks the whole path before it makes anything.

## Not done

Sorting keys on output (`--sort-keys`), `json.local`, streaming large inputs, comments or other
JSON5 extensions, a `json.isvalid`, copying a subtree into a slot of another document (`json.copy`
makes a whole document), and a one-call way to turn a JSON array into a `data.array`.

## Tests

`test/unit/json/*.test.sh`, in every shell: every function's statuses, paths, escapes in both
directions, a hostile-text test (keys and values with `$(...)`, backquotes, `;` are never run), text
longer than the window, repeated keys, keys with `%`, 0x1E, 0x1F or nothing in them, and a list of
invalid inputs that must all be refused. The `dash` target runs `/bin/dash` against the defaults, and
every case passes: `json.length` of a string counts with `str.len`, which counts UTF-8 characters
under dash too (its `${#s}` counts bytes).
`json.lasterror` has a `test_perf`, measured at 6 us under dash and 13 us under bash 5.

Checked against Python's `json` module, outside the unit tests: 120 random documents (any Unicode,
control characters, `\u` escapes, surrogate pairs, nesting to 6 levels, indented, tab-indented and
compact, white space around) read and written compact and pretty in all four shells, all 720 outputs
equal to the input as data; 36 invalid documents refused in every shell; and the 140 KB document's
compact and pretty output identical, byte for byte, to Python's `separators=(',',':')` and `indent=2`.
