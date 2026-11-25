shlibs.import data.array.isarray

# fs.file.lines for bash 4+: see the default.  mapfile -t reads every line in one builtin (a last line
# with no newline included) into the native array that data.array.* uses in bash.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/fs/file/lines"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__fs_file_lines() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [[ -n "$1" ]] || return 1
    shlibs.isvarname "$2" || return 2
    if [[ "$1" == - ]]; then
        mapfile -t "$2"
    else
        [[ -d "$1" || ! -r "$1" ]] && return 1
        mapfile -t "$2" < "$1"
    fi
}
