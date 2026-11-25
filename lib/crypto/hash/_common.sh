
# sh: the byte arrays of data.bytes are data.array.* proxies, and dash has no native arrays to bridge.
# Copy one proxy array into another; data.array.slice clears DST first and works for any length.
shlibs.import data.array.slice

__crypto_hash_copy_in() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    data.array.slice "$1" 0 '' "$2" || return 2
}
