# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See ecdsa.  zsh: ecdsa.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_sig_ecdsa_zm
shlibs.base bash
__crypto_zport_new __crypto_sig_ecdsa_zm __crypto_sig_
