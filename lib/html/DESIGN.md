<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/html: what a crawler needs from HTML

Not an HTML parser: just enough to find a page's links, for `net.http.crawl` (wget's `-r` and `--mirror`).
One file per function, for every shell.

| function | meaning |
|---|---|
| `html.links FILE ARRAY [BASEVAR]` | every `href` and `src` value in FILE, in order, into ARRAY; BASEVAR gets the first `<base href>` |

## Decisions

- **One tag per line.** `tr` turns newlines into spaces and starts a line at each `<` (one pipeline per
  file), and `read` takes the lines: linear in the size of the page, where cutting `${s#*<}` from a
  string variable copies the rest of the page for every tag. In bash and zsh a native split could
  avoid the pipeline; the fetch that produced the page costs far more, so there is one file for now.
- **Skipped**: comments, and the text inside `<script>` and `<style>` (a `<` there is not a tag); a
  `<script src>` is still a link. A `<` inside a quoted attribute value would split the tag; pages
  rarely have one.
- **Attributes**: quoted with `"` or `'`, or unquoted; names in any case; `&amp; &lt; &gt; &quot; &#39;
  &apos;` decoded. Every tag's `href` and `src` is a link (`a`, `area`, `link`, `img`, `script`,
  `iframe`, `frame`, `embed`, `source`...), which is what wget's `-r` follows by default. Not read:
  `srcset`, CSS `url()`, `<object data>`, `<meta http-equiv=refresh>`.
- **Values are not checked or resolved**: the caller resolves them with `net.http.url.resolve` against the
  page's URL (or BASEVAR) and drops the schemes it does not follow.

## Tests

`test/unit/html/links.test.sh`, all shells. The `dash` target runs `/bin/dash` against the one default
file; all cases pass.
