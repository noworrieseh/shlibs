# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# See mktemp.  zsh: the default, with -d done by the zf_mkdir builtin (zsh/files), which fails when the
# name exists, without a process.  Where zsh/files cannot be loaded, the default's ext.fs.mkdir is kept.
shlibs.base

zmodload -F zsh/files b:zf_mkdir 2>/dev/null

if (( ${+builtins[zf_mkdir]} )); then
    __fs_file_mktemp_dir() { zf_mkdir -m 700 -- "$1" 2>/dev/null; }
fi
