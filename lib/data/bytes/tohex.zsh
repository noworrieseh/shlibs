
# See tohex.  zsh: as tohex.bash, one printf over the whole array (__data_bytes_valid_fmt in
# valid.zsh).
shlibs.import data.bytes.valid

__data_bytes_tohex() {
    __data_bytes_valid_fmt "$1" '%02x' 2 || return 2
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        : ${(P)2::=$__data_bytes_valid_out}
    else
        print -r -- "$__data_bytes_valid_out"
    fi
}
