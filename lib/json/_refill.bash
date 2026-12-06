# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# __json_refill RESTVAR MIDVAR BUFVAR MOREVAR TMP (see _refill).  bash 3.2 on, and zsh (_refill.zsh
# sources this file): moves the next 512 characters to the end of RESTVAR, from MIDVAR, which is
# refilled with 8192 characters of BUFVAR when it runs out (TMP is not used).  Taking a token off the
# front of the text then copies a window of a few hundred bytes, and a refill a few KB: the two
# levels keep both copies short (one level of 2048 characters was 1.7 times slower, see DESIGN.md).
__json_refill() {
    eval "if [ -z \"\$$2\" ]; then $2=\${$3:0:8192}; $3=\${$3:8192}; fi
          $1=\$$1\${$2:0:512}; $2=\${$2:512}
          if [ -n \"\$$2\" ] || [ -n \"\$$3\" ]; then $4=1; else $4=0; fi"
}

__json_refill_end() {
    return 0
}
