# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See rsa_pkcs1.  zsh: rsa_pkcs1.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_sig_rsa_pkcs1_zm
shlibs.base bash
__crypto_zport_new __crypto_sig_rsa_pkcs1_zm __crypto_sig_
