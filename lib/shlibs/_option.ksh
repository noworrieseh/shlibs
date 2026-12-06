# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# __shlibs_option_push ON OPT... (see _option): the default, which reads the options that have a letter
# from $- (ksh93 uses the same letters: noglob f, notify b, noclobber C ...) and keeps the same stack.
#
# __shlibs_option_was OPT VAR (see _option), for an option without a letter (pipefail, markdirs,
# globstar ...): ksh93's `set +o` is one line, `set --default --braceexpand --pipefail ...`, that lists
# only the options that are on; `set -o` lists every option, `NAME  on|off`, one per line.
__shlibs_option_was() {
    case " $(set +o) " in
        *" --$1 "*) eval "$2=-"; return 0 ;;
    esac
    case "
$(set -o)" in
        *"
$1 "*) eval "$2=+"; return 0 ;;
    esac
    return 1
}
