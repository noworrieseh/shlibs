# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Helpers for the data.sequence tests (source it after the `# import:` lines).

# walk SEQ   put the numbers of SEQ into W, each followed by a space, by walking a cursor over it
# ("1 4 7 10 "; an empty sequence gives ""), so a test states a sequence by what it yields and not by the
# text data.sequence.new keeps it in (which is opaque).  Status 2 when SEQ is not a sequence.
walk() {
    W=
    data.sequence.iter "$1" __w_it || return $?
    while data.sequence.next __w_it __w_n; do W="$W$__w_n "; done
    return 0
}
