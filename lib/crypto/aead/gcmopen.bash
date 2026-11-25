shlibs.import data.array.isarray

# See gcmopen.  bash 4.3+: the decryption in gcmseal.bash (from bashcurl's bash_crypto.sh).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/aead/gcmopen"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.aead.gcmseal

# crypto.aead.gcmopen KEY IV AAD CIPHERTEXT TAG OUT   AES-128-GCM decryption; status 1 when the tag does not match
__crypto_aead_gcmopen() {
    data.array.isarray "$6" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 6 ]] || return 2
  local __crypto_aead_gcmopen_ok=0
  __crypto_aead_gcm_decrypt "$1" "$2" "$3" "$4" "$5" "$6" __crypto_aead_gcmopen_ok
  (( __crypto_aead_gcmopen_ok == 1 ))
}
