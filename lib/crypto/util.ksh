# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base dash

# See util.dash, which ksh93 runs, as it runs the POSIX crypto code (the defaults of asn1, sig, kx and
# x509): ksh93's data.array is native, so an element is NAME[I] and the length ${#NAME[@]}.
__CRYPTO_AE='[' __CRYPTO_AZ=']'
__crypto_na_len() {
  if data.array.isarray "$1"; then eval "$2=\${#$1[@]}"; else eval "$2="; fi
}
