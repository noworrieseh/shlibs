# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See _common.  zsh: _common.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_x509_common_zm
shlibs.base bash
__crypto_zport_new __crypto_x509_common_zm __crypto_x509_
