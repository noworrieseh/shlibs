# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.sem.run for zsh: the default, with CMD started with <&0 alone: zsh keeps a background command's stdin when it is
# redirected, so it needs no copy of stdin (and in a subshell zsh lost a job started inside a { ... & } 9<&0 group: `wait`
# said "not a child of this shell" for about 1 in 1000 very short jobs, measured 2026-12-09).
shlibs.base

__proc_sem_bg() {
    __proc_start_run "$@" <&0 &
}
