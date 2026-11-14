# cmd.mktemp for zsh: the default, with -d done by the zf_mkdir builtin (zsh/files), which fails
# when the name exists, as mktemp needs.
. "${SHLIBS_LIB}/cmd/mktemp"

zmodload -F zsh/files b:zf_mkdir 2>/dev/null

__cmk_canmkdir() { (( ${+builtins[zf_mkdir]} )); }
__cmk_mkdir() { zf_mkdir -m 700 -- "$1" 2>/dev/null; }
