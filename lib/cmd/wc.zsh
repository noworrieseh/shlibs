
# See wc.  The bash code, run with shwordsplit (zsh does not split an unquoted $var otherwise);
# functions -c (zsh 5.8+) keeps the bash version under another name.
. "${SHLIBS_LIB}/cmd/wc.bash"
functions -c __cmd_wc __cmd_wc_bash

__cmd_wc() {
    setopt localoptions shwordsplit noksharrays
    __cmd_wc_bash "$@"
}
