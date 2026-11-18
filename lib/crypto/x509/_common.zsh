
# See _common.  zsh: _common.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_x509_common_zm
. "${SHLIBS_LIB}/crypto/x509/_common.bash"
__crypto_zport_new __crypto_x509_common_zm __crypto_x509_
