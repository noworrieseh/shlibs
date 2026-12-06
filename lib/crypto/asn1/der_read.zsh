# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See der_read.  zsh: der_read.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_asn1_der_read_zm
shlibs.base bash
__crypto_zport_new __crypto_asn1_der_read_zm __crypto_asn1_der_read
