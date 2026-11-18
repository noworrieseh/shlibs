
# See rsa_pss.  zsh: rsa_pss.bash, rewritten for zsh as it is read (see crypto/util.zsh).
shlibs.import crypto.util
__crypto_zport_mark __crypto_sig_rsa_pss_zm
. "${SHLIBS_LIB}/crypto/sig/rsa_pss.bash"
__crypto_zport_new __crypto_sig_rsa_pss_zm __crypto_sig_
