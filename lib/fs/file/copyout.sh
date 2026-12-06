# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import ext.fs.cat

# See copyout.  sh (dash): one ext.fs.cat on FILE itself, not on a descriptor.  The default's io.fd.open
# would take one of dash's descriptors 3 to 9, and a caller may be holding several (a net.tcp connection
# in sh is two); the cat opens FILE in its own process, and the default ends in that same one cat anyway
# (io.fd.copyall).  `-` is the cat's standard input, as it is io.fd.open's.  A FILE that starts with -
# is passed as ./FILE, so it cannot be taken for an option.
__fs_file_copyout() {
    [ $# -eq 1 ] && [ -n "$1" ] || return 2
    case $1 in -?*) set -- "./$1" ;; esac
    ext.fs.cat "$1" 2>/dev/null || return 1
}
