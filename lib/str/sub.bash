
# See sub.  bash and zsh cut with ${1:START:LEN} (START and LEN are already in range, so bash 3's
# lack of negative LEN does not matter, and $ in front keeps zsh from reading them as modifiers).
. "${SHLIBS_LIB}/str/sub"

__str_sub_take() {
    eval "$4=\${1:\$2:\$3}"
}
