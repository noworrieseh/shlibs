#!/bin/sh
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# install.sh   install shlibs from this source tree (a checkout or an unpacked release)
#
# Usage:
#   ./install.sh [--prefix DIR] [--destdir DIR]
#   ./install.sh --uninstall [--prefix DIR] [--destdir DIR]
#
#   --prefix DIR    where to install: ~/.local by default, /usr/local when run as root
#   --destdir DIR   put the files under DIR instead, for a package; the paths written into them are still
#                   PREFIX's, and the install is not checked
#   --uninstall     remove shlibs from PREFIX: every version, the bin/shlibs link and the docs
#   -h, --help      show this help
#
# What it installs, from the files of this tree (in a git checkout, the files git does not ignore):
#   PREFIX/bin/shlibs            -> ../share/shlibs/current/shlibs
#   PREFIX/share/shlibs/current  -> VERSION
#   PREFIX/share/shlibs/VERSION/ shlibs (told the directory it is installed in), VERSION, lib/ and
#                                bin/: a link for each lib/cmd command (curl, wc ...), to put on PATH if wanted
#   PREFIX/share/doc/shlibs/     README.md GUIDE.md SHELLS.md LICENSE, design/<library>/DESIGN.md
# Not installed: lib/deprecated, lib/hellorld and the tests.
# The same version installed again is replaced; other versions stay, so `current` can be moved back.
# Nothing is downloaded, and no shell startup file is changed.
#
# POSIX sh (dash, bash 3.2), with cp, mkdir, ln, mv, rm, chmod, sed, grep and readlink.

umask 022
nl='
'

die() {
    printf 'install.sh: %s\n' "$*" >&2
    exit 1
}

usage() {
    sed -n '2,/^$/{
/^# Copyright/d
/^# SPDX-License-Identifier/d
s/^# \{0,1\}//p
}' "$0"
}

# is_ours LINK   status 0 when LINK is a link into share/shlibs, as this script makes bin/shlibs
is_ours() {
    [ -L "$1" ] || return 1
    case $(readlink "$1") in *share/shlibs/*) return 0 ;; esac
    return 1
}

# relink TARGET LINK   make LINK a link to TARGET, replacing the link there by a rename where mv can
# (GNU mv -T, BSD mv -h: without them mv would move the new link into the directory LINK points to)
relink() {
    __rl_t=${2%/*}/.${2##*/}.$$
    rm -f "$__rl_t"
    ln -s "$1" "$__rl_t" || return 1
    mv -T "$__rl_t" "$2" 2>/dev/null || mv -h "$__rl_t" "$2" 2>/dev/null ||
        { rm -f "$2" && mv "$__rl_t" "$2"; }
}

# ---- arguments ---------------------------------------------------------------

prefix= destdir= uninstall=0
while [ $# -gt 0 ]; do
    case $1 in
        --prefix) [ $# -ge 2 ] || die "--prefix needs a directory"; prefix=$2; shift ;;
        --prefix=*) prefix=${1#*=} ;;
        --destdir) [ $# -ge 2 ] || die "--destdir needs a directory"; destdir=$2; shift ;;
        --destdir=*) destdir=${1#*=} ;;
        --uninstall) uninstall=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
    shift
done

if [ -z "$prefix" ]; then
    if [ "$(id -u)" = 0 ]; then prefix=/usr/local; else prefix=$HOME/.local; fi
fi
for __d in prefix destdir; do
    eval "__v=\$$__d"
    while :; do case $__v in ?*/) __v=${__v%/} ;; *) break ;; esac; done
    case $__v in
        '') ;;
        /) die "--$__d cannot be /" ;;
        /*) ;;
        *) die "--$__d must be an absolute path: $__v" ;;
    esac
    # the prefix is written into the loader, inside '...' and through sed
    case $__v in
        *\'*|*'|'*|*'&'*|*'\'*|*"$nl"*) die "--$__d cannot contain ' | & \\ or a newline: $__v" ;;
    esac
    eval "$__d=\$__v"
done

root=$destdir$prefix
share=$root/share/shlibs
docdir=$root/share/doc/shlibs
link=$root/bin/shlibs

# ---- uninstall ---------------------------------------------------------------

if [ "$uninstall" = 1 ]; then
    found=0
    if is_ours "$link"; then rm -f "$link" || die "cannot remove $link"; found=1; fi
    if [ -d "$share" ]; then rm -rf "$share" || die "cannot remove $share"; found=1; fi
    if [ -d "$docdir" ]; then rm -rf "$docdir" || die "cannot remove $docdir"; found=1; fi
    if [ "$found" = 1 ]; then
        printf 'Removed shlibs from %s\n' "$root"
    else
        printf 'shlibs is not installed in %s\n' "$root"
    fi
    exit 0
fi

# ---- the source tree ---------------------------------------------------------

case $0 in */*) src=${0%/*} ;; *) src=. ;; esac
src=$(cd "$src" && pwd -P) || die "cannot find the source tree"
[ -f "$src/shlibs" ] && [ -f "$src/lib/shlibs/source" ] && [ -f "$src/VERSION" ] ||
    die "not a shlibs source tree: $src (install.sh installs the tree it is in)"

version=
IFS= read -r version < "$src/VERSION"
case $version in
    ''|.*|*[!0-9A-Za-z._+-]*) die "VERSION is not a version: '$version'" ;;
esac

vdir=$share/$version
home=$prefix/share/shlibs/$version          # what the loader is told: PREFIX's place, not DESTDIR's
tmp=$share/.$version.tmp.$$
old=$share/.$version.old.$$
tmpdoc=$root/share/doc/.shlibs.tmp.$$
trap 'rm -rf "$tmp" "$old" "$tmpdoc"' EXIT
trap 'exit 1' HUP INT TERM

if [ -e "$link" ] || [ -L "$link" ]; then
    is_ours "$link" || die "$link exists and is not a link to shlibs: remove it or choose another --prefix"
fi

# files   the files of the tree that may be installed, one per line: in a git checkout, what git tracks
# or would (nothing it ignores, such as old/); otherwise every file
files() {
    if [ -e "$src/.git" ] && command -v git >/dev/null 2>&1; then
        (cd "$src" && git -c core.quotepath=off ls-files --cached --others --exclude-standard -- lib)
    else
        (cd "$src" && find lib -type f)
    fi
}

# ---- build the version beside the install, then move it in -------------------

mkdir -p "$tmp" "$tmpdoc/design" || die "cannot create $tmp"
lastdir=
while IFS= read -r f; do
    case $f in
        lib/deprecated/*|lib/hellorld|lib/hellorld/*) continue ;;
        lib/*.md) dst=$tmpdoc/design/${f#lib/} ;;
        *) dst=$tmp/$f ;;
    esac
    [ -f "$src/$f" ] || continue        # tracked, but deleted in the working tree
    d=${dst%/*}
    if [ "$d" != "$lastdir" ]; then
        mkdir -p "$d" || die "cannot create $d"
        lastdir=$d
    fi
    cp "$src/$f" "$dst" || die "cannot copy $f"
done <<EOF
$(files)
EOF
[ -f "$tmp/lib/shlibs/source" ] || die "no library files were found in $src/lib"
cp "$src/VERSION" "$tmp/VERSION" || die "cannot copy VERSION"

# the loader, told where it is installed (dash cannot find out for itself when it is sourced)
sed "s|^__shlibs_home=''\$|__shlibs_home='$home'|" "$src/shlibs" > "$tmp/shlibs" || die "cannot write the loader"
grep -qxF "__shlibs_home='$home'" "$tmp/shlibs" ||
    die "the loader has no line __shlibs_home='' to write the install directory in"

# a link for each lib/cmd command: run through it, shlibs runs cmd.NAME
mkdir -p "$tmp/bin" || die "cannot create $tmp/bin"
for f in "$tmp"/lib/cmd/*; do
    c=${f##*/}
    case $c in shlibs|_*|*.*|*[!A-Za-z0-9_]*) continue ;; esac
    [ -f "$f" ] || continue
    ln -s ../shlibs "$tmp/bin/$c" || die "cannot link $c"
done

for f in README.md GUIDE.md SHELLS.md LICENSE; do
    if [ -f "$src/$f" ]; then cp "$src/$f" "$tmpdoc/$f" || die "cannot copy $f"; fi
done

# readable by everyone, whatever the modes in the tree
chmod -R a+rX "$tmp" "$tmpdoc" && chmod 755 "$tmp/shlibs" || die "cannot set the file modes"

if [ -e "$vdir" ]; then mv "$vdir" "$old" || die "cannot move the installed $version aside"; fi
mv "$tmp" "$vdir" || die "cannot move $version into $share"
rm -rf "$old"
relink "$version" "$share/current" || die "cannot link $share/current"
mkdir -p "$root/bin" || die "cannot create $root/bin"
relink ../share/shlibs/current/shlibs "$link" || die "cannot link $link"
rm -rf "$docdir" && mv "$tmpdoc" "$docdir" || die "cannot install the docs in $docdir"

printf 'Installed shlibs %s in %s\n' "$version" "$vdir"
printf '  %s -> ../share/shlibs/current/shlibs\n' "$link"
printf '  docs in %s\n' "$docdir"
[ -z "$destdir" ] || exit 0

# ---- check the install -------------------------------------------------------

# check   with only PREFIX/bin added to PATH and no other environment: `. shlibs` in each shell found on
# PATH, a #!/usr/bin/env shlibs script, and shlibs -V.  Status 1 when any of them fails.
check() {
    __c_t=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-install.XXXXXX") || return 1
    printf '%s\n' '. shlibs' 'shlibs.import str.upper' 'str.upper ok __r' '[ "$__r" = OK ]' > "$__c_t/source.sh"
    printf '%s\n' '#!/usr/bin/env shlibs' 'shlibs.import str.upper' 'str.upper ok __r' '[ "$__r" = OK ]' > "$__c_t/run"
    chmod 755 "$__c_t/run"
    __c_path=$prefix/bin:$PATH
    __c_bad=0 __c_seen=
    for __c_s in bash /bin/bash zsh dash ksh; do
        __c_p=$(command -v "$__c_s" 2>/dev/null) || continue
        case $__c_p in /*) ;; *) continue ;; esac
        __c_dup=0
        for __c_q in $__c_seen; do [ "$__c_p" -ef "$__c_q" ] && __c_dup=1; done
        [ "$__c_dup" = 0 ] || continue
        __c_seen="$__c_seen $__c_p"
        if (cd "$__c_t" && env -i HOME="$HOME" PATH="$__c_path" "$__c_p" ./source.sh) > "$__c_t/out" 2>&1; then
            printf '  . shlibs in %s: ok\n' "$__c_p"
        else
            printf '  . shlibs in %s: FAILED\n' "$__c_p"
            sed 's/^/    /' "$__c_t/out"
            __c_bad=1
        fi
    done
    if (cd "$__c_t" && env -i HOME="$HOME" PATH="$__c_path" ./run) > "$__c_t/out" 2>&1; then
        printf '  #!/usr/bin/env shlibs: ok\n'
    else
        printf '  #!/usr/bin/env shlibs: FAILED\n'
        sed 's/^/    /' "$__c_t/out"
        __c_bad=1
    fi
    __c_v=$(env -i HOME="$HOME" PATH="$__c_path" "$prefix/bin/shlibs" -V 2>&1)
    if [ "$__c_v" = "shlibs $version" ]; then
        printf '  shlibs -V: %s\n' "$__c_v"
    else
        printf '  shlibs -V: FAILED: %s\n' "$__c_v"
        __c_bad=1
    fi
    rm -rf "$__c_t"
    return $__c_bad
}

printf 'Checking it:\n'
check || die "the installed shlibs does not work (see above)"

case ":$PATH:" in
    *":$prefix/bin:"*) ;;
    *) printf '\n%s/bin is not on PATH. Add it, for example in ~/.profile:\n  export PATH="%s/bin:$PATH"\n' \
           "$prefix" "$prefix" ;;
esac
printf '\nScripts load it with `. shlibs`, or run with `#!/usr/bin/env shlibs`.\n'
printf 'The commands (curl, wc ...) are in %s/share/shlibs/current/bin, to put on PATH if wanted.\n' "$prefix"
