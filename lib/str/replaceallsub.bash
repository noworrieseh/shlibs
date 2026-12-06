# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See replaceallsub.  bash (3.2 on) and zsh replace in one expansion.  Both SUB and REP are quoted: a
# quoted SUB is literal text (`*`, `[`, a leading `#` or `%`), and a quoted REP keeps `&` and `\`
# literal under bash 5.2+'s patsub_replacement, where an unquoted `&` is the matched text.  Checked
# in bash 3.2 and 5.3 and zsh 5.9 (DESIGN.md, "No ${s/PAT/REP} anywhere").
shlibs.base

__str_replaceallsub_do() {
    case $2 in '') return 1 ;; esac
    # one eval: the test and the replacement (two evals and a local copy cost about 20% more)
    eval "case \${$1} in *\"\$2\"*) $1=\${$1//\"\$2\"/\"\$3\"} ;; *) return 1 ;; esac"
}
