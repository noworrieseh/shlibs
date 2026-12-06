#!/bin/sh
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# mkinstaller.sh   build a standalone installer for shlibs: one script with the installed tree appended
#
# Usage:
#   ./mkinstaller.sh [-o FILE]
#
#   -o FILE   write the installer to FILE (default: dist/shlibs-VERSION-install.sh)
#   -h, --help
#
# How it is built:
#   1. install.sh installs this tree into a temporary root (--destdir) under a placeholder prefix, so the
#      directory structure is exactly what an install makes: bin/, share/shlibs/VERSION, share/doc/shlibs.
#   2. A gzipped tar of that root is made with paths relative to it (./bin, ./share/...).
#   3. The tar is appended to the installer script (a stub that ends in a marker line).
# The installer unpacks the archive under the PREFIX it is given, writes that PREFIX into the loader
# (the one place the placeholder appears) and links bin/shlibs; nothing else is needed on the target but
# POSIX sh, tar, gzip, cksum, sed, grep and tail.  The tree must have the files you want installed: in a git
# checkout that is what git tracks or would (see install.sh), so uncommitted work is included.
#
# POSIX sh (dash, bash 3.2), with tar, gzip, cksum, sed, find, grep and mktemp.

umask 022

die() {
    printf 'mkinstaller.sh: %s\n' "$*" >&2
    exit 1
}

usage() {
    sed -n '2,/^$/{
/^# Copyright/d
/^# SPDX-License-Identifier/d
s/^# \{0,1\}//p
}' "$0"
}

# ---- arguments ---------------------------------------------------------------

out=
while [ $# -gt 0 ]; do
    case $1 in
        -o) [ $# -ge 2 ] || die "-o needs a file name"; out=$2; shift ;;
        -o?*) out=${1#-o} ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
    shift
done

case $0 in */*) src=${0%/*} ;; *) src=. ;; esac
src=$(cd "$src" && pwd -P) || die "cannot find the source tree"
[ -f "$src/install.sh" ] && [ -f "$src/shlibs" ] && [ -f "$src/lib/shlibs/source" ] && [ -f "$src/VERSION" ] ||
    die "not a shlibs source tree: $src"

version=
IFS= read -r version < "$src/VERSION"
case $version in
    ''|.*|*[!0-9A-Za-z._+-]*) die "VERSION is not a version: '$version'" ;;
esac

[ -n "$out" ] || out=$src/dist/shlibs-$version-install.sh
case $out in */*) outdir=${out%/*} ;; *) outdir=. ;; esac
[ -n "$outdir" ] || outdir=/
mkdir -p "$outdir" || die "cannot create $outdir"

# the prefix the tree is installed under for the archive; the installer replaces it (it must be absolute and
# free of the characters install.sh refuses)
placeholder=/__SHLIBS_PREFIX__

tmp=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-mkinstaller.XXXXXX") || die "cannot create a temporary directory"
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

# ---- install into the temporary root -----------------------------------------

sh "$src/install.sh" --prefix "$placeholder" --destdir "$tmp/root" > "$tmp/install.log" 2>&1 ||
    { cat "$tmp/install.log" >&2; die "install.sh failed"; }
root=$tmp/root$placeholder
loader=$root/share/shlibs/$version/shlibs
[ -f "$loader" ] || die "install.sh did not install shlibs $version in $root"

# the archive must move to any prefix: the placeholder may be in the loader and nowhere else, and no link
# may point to an absolute path
found=$(find "$root" -type f -exec grep -lF "$placeholder" {} + 2>/dev/null)
[ "$found" = "$loader" ] || die "the placeholder prefix is not only in the loader: $found"
abs=$(find "$root" -type l -exec sh -c 'for l; do case $(readlink "$l") in /*) printf "%s\n" "$l" ;; esac; done' sh {} +)
[ -z "$abs" ] || die "links to absolute paths cannot move with the archive: $abs"

# ---- the archive: paths relative to the root ----------------------------------

COPYFILE_DISABLE=1      # macOS tar: no ._ files in the archive
export COPYFILE_DISABLE
# plain ustar: no pax extended headers, so none of the builder's extended attributes (macOS adds
# com.apple.provenance to files) reach the archive, where GNU tar would warn about each one
(cd "$root" && tar --format=ustar -cf "$tmp/payload.tar" .) || die "tar failed (the archive is plain ustar: a path over 100 characters, or 255 with a directory part, does not fit)"
gzip -9n < "$tmp/payload.tar" > "$tmp/payload.tgz" || die "gzip failed"
cksum=$(cksum < "$tmp/payload.tgz") || die "cksum failed"       # "CRC SIZE": the installer checks both

built=$(date -u '+%Y-%m-%d')
if [ -e "$src/.git" ] && command -v git >/dev/null 2>&1; then
    rev=$(git -C "$src" rev-parse --short HEAD 2>/dev/null)
    if [ -n "$rev" ]; then
        if [ -n "$(git -C "$src" status --porcelain -- lib shlibs VERSION 2>/dev/null)" ]; then
            rev="$rev, with uncommitted changes"
        fi
        built="$built from commit $rev"
    fi
fi

# ---- the stub, then the archive ----------------------------------------------

cat > "$tmp/stub" <<'STUB_EOF'
#!/bin/sh
# shlibs-@VERSION@-install.sh   standalone installer for shlibs @VERSION@
#
# Usage:
#   sh shlibs-@VERSION@-install.sh [--prefix DIR] [--destdir DIR]
#   sh shlibs-@VERSION@-install.sh --uninstall [--prefix DIR] [--destdir DIR]
#
#   --prefix DIR    where to install: ~/.local by default, /usr/local when run as root
#   --destdir DIR   put the files under DIR instead, for a package; the paths written into them are still
#                   PREFIX's, and the install is not checked
#   --uninstall     remove shlibs from PREFIX: every version, the bin/shlibs link and the docs
#   -h, --help      show this help
#
# This script carries what install.sh installs, as a gzipped tar appended to it, and unpacks it under PREFIX:
#   PREFIX/bin/shlibs            -> ../share/shlibs/current/shlibs
#   PREFIX/share/shlibs/current  -> @VERSION@
#   PREFIX/share/shlibs/@VERSION@/  shlibs (told the directory it is installed in), VERSION, lib/ and
#                                bin/: a link for each lib/cmd command (curl, wc ...), to put on PATH if wanted
#   PREFIX/share/doc/shlibs/     README.md GUIDE.md SHELLS.md LICENSE, design/<library>/DESIGN.md
# The same version installed again is replaced; other versions stay, so `current` can be moved back.
# Nothing is downloaded, and no shell startup file is changed.  Run it as a file (sh FILE or ./FILE), not
# from a pipe: it reads its own archive.
#
# Built by mkinstaller.sh on @BUILT@.
#
# POSIX sh (dash, bash 3.2), with tar, gzip, cksum, tail, mv, rm, ln, chmod, sed, grep and readlink.

umask 022
nl='
'
version='@VERSION@'
placeholder='@PLACEHOLDER@'
payload_cksum='@CKSUM@'

die() {
    printf 'shlibs-install: %s\n' "$*" >&2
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

# ---- the archive ---------------------------------------------------------------

for __t in tar gzip cksum tail sed grep; do
    command -v "$__t" >/dev/null 2>&1 || die "$__t is needed and was not found"
done
[ -f "$0" ] || die "run this installer as a file (sh FILE), not from a pipe: it reads its own archive"

# the archive starts on the line after the marker line that ends this script
first=$(LC_ALL=C sed -n '/^__SHLIBS_PAYLOAD_BELOW__$/{=;q;}' "$0")
[ -n "$first" ] || die "no archive found in $0"
first=$((first + 1))
sum=$(tail -n +"$first" "$0" | cksum)
[ "$sum" = "$payload_cksum" ] || die "the archive in $0 is damaged or cut short: download it again"

vdir=$share/$version
home=$prefix/share/shlibs/$version          # what the loader is told: PREFIX's place, not DESTDIR's
stage=$root/.shlibs-install.$$              # inside the prefix, so the moves below are renames
old=$share/.$version.old.$$
trap 'rm -rf "$stage" "$old"' EXIT
trap 'exit 1' HUP INT TERM

if [ -e "$link" ] || [ -L "$link" ]; then
    is_ours "$link" || die "$link exists and is not a link to shlibs: remove it or choose another --prefix"
fi

# ---- unpack beside the install, tell the loader where it is, then move it in -------

mkdir -p "$stage" || die "cannot create $stage (no permission? try --prefix DIR)"
# -o: files belong to the user running this, not to whoever built the archive
tail -n +"$first" "$0" | gzip -dc | (cd "$stage" && tar -xof -) || die "cannot unpack the archive in $stage"

loader=$stage/share/shlibs/$version/shlibs
[ -f "$loader" ] || die "the archive has no shlibs $version"

# the loader, told where it is installed (dash cannot find out for itself when it is sourced)
sed "s|^__shlibs_home='$placeholder/share/shlibs/$version'\$|__shlibs_home='$home'|" "$loader" > "$loader.new" ||
    die "cannot write the loader"
grep -qxF "__shlibs_home='$home'" "$loader.new" || die "the loader has no line to write the install directory in"
mv "$loader.new" "$loader" || die "cannot write the loader"

# readable by everyone, whatever the modes in the archive
chmod -R a+rX "$stage" && chmod 755 "$loader" || die "cannot set the file modes"

mkdir -p "$share" "$root/bin" "$root/share/doc" || die "cannot create the install directories in $root"
if [ -e "$vdir" ]; then mv "$vdir" "$old" || die "cannot move the installed $version aside"; fi
mv "$stage/share/shlibs/$version" "$vdir" || {
    [ ! -e "$old" ] || mv "$old" "$vdir"
    die "cannot move $version into $share"
}
rm -rf "$old"
relink "$version" "$share/current" || die "cannot link $share/current"
relink ../share/shlibs/current/shlibs "$link" || die "cannot link $link"
if [ -d "$stage/share/doc/shlibs" ]; then
    rm -rf "$docdir" && mv "$stage/share/doc/shlibs" "$docdir" || die "cannot install the docs in $docdir"
fi

printf 'Installed shlibs %s in %s\n' "$version" "$vdir"
printf '  %s -> ../share/shlibs/current/shlibs\n' "$link"
printf '  docs in %s\n' "$docdir"
[ -z "$destdir" ] || exit 0

# ---- check the install -------------------------------------------------------

# check   with only PREFIX/bin added to PATH and no other environment: `. shlibs` in each shell found on
# PATH, a #!/usr/bin/env shlibs script, and shlibs -V.  Status 1 when any of them fails.
# (the same check as install.sh)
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
exit 0
__SHLIBS_PAYLOAD_BELOW__
STUB_EOF

sed -e "s|@VERSION@|$version|g" \
    -e "s|@PLACEHOLDER@|$placeholder|g" \
    -e "s|@CKSUM@|$cksum|g" \
    -e "s|@BUILT@|$built|g" "$tmp/stub" > "$tmp/installer" || die "cannot write the installer"
cat "$tmp/payload.tgz" >> "$tmp/installer" || die "cannot append the archive"
chmod 755 "$tmp/installer" || die "cannot set the installer's mode"
mv "$tmp/installer" "$out" || die "cannot write $out"

printf 'Wrote %s: shlibs %s, archive %s bytes\n' "$out" "$version" "${cksum#* }"
