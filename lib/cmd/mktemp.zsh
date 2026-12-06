# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# cmd.mktemp for zsh: the default, with -d allowed when the zf_mkdir builtin (zsh/files) is there;
# fs.file.mktemp (mktemp.zsh) then makes the directory with it, without a process.
shlibs.base

zmodload -F zsh/files b:zf_mkdir 2>/dev/null

__cmk_canmkdir() { (( ${+builtins[zf_mkdir]} )); }
