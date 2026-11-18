# lib/crypto/x509: certificate chain verification

`crypto.x509.verify HOST CABUNDLE CHAINFILE` checks the PEM chain in CHAINFILE (the server's certificate
first) for HOST against the PEM trust anchors in CABUNDLE. Status 0 valid; 1 invalid, with the reason in
`X509_ERROR` (e.g. `certificate hostname does not match`, `cannot read nope.pem`); 2 usage.

Pure bash 4.3+ (`verify.bash`, bashcurl's `bash_cert.sh` renamed: `bcert_` became `__crypto_x509_`,
`BCERT_ERROR` became `X509_ERROR`), and pure zsh through the same file (`verify.zsh`, below). The
default file is a full port for bash 3.2 and sh: namerefs became `eval` copies, the associative
expression tables became scalar variables or native arrays, and the generated arithmetic is unchanged.
It works on native arrays and on the `data.array.*` proxy representation; callers may use either.

What it checks: DER parsing of each certificate (an unknown critical extension is rejected), the
validity dates, HOST against the subjectAltName DNS names (a leading `*.` wildcard label) or IP
addresses (a SAN is required; the common name is not used), extended key usage serverAuth and key
usage digitalSignature on the leaf, issuers that are CAs (with keyCertSign when key usage is present),
issuer/subject linking to an anchor in CABUNDLE, and the signatures: ECDSA P-256 and P-384 with
SHA-256/384, and RSA PKCS#1 v1.5 and PSS.

## Decisions

- **Signature arithmetic is generated expressions.** The elliptic-curve and RSA arithmetic follows
  lib/crypto (see its DESIGN.md): a number is limbs in scalar variables, and a whole field
  multiplication, or a whole point doubling or addition, is one generated arithmetic expression
  (`__crypto_x509_ff_gen`, `__crypto_x509_ec_init`). Montgomery multiplication with R well above the modulus, so
  values stay unreduced between operations (the comments on the point formulas track their size).
  For the curves: 29-bit limbs (10 for P-256, 14 for P-384), the primes written as four signed
  power-of-two digits so a reduction step is four terms, u1*G + u2*Q with one shared run of doublings
  and signed digits (NAF), and the inverse mod n by exponentiation. For RSA: 26-bit limbs, and the
  expression is written for its variables directly (substituting names into a 140 KB template took
  longer than the arithmetic).
  Times (bash 5.3, Apple silicon): ECDSA P-256 about 0.5 s (was 11 s), P-384 about 1.2 s (was 32 s),
  RSA-2048 about 0.3 s (was 9 s; half of that is generating the expression for the modulus). The
  portable default runs the same expressions on a local array of limb variables; the test chain takes
  about 0.92 s under sh (bash 5.3, Apple silicon), against 0.35 s for `verify.bash`.
- **Portable default keeps the caller's representation out of it.** `verify.bash` uses namerefs to read
  its array arguments and write the byte outputs; `verify` copies them in and out with `eval`. The
  sh byte and hash functions use `data.array.*` proxy variables (`NAME__a_N`) rather than native arrays,
  so the local helpers convert in both directions at the boundary. A string accumulator such as a
  generated expression must stay a scalar: copying it in and out as an array loses commas and `#`
  substitutions. The EC expression tables are stored as scalars (with shell metacharacters quoted in
  the `eval`), not associative arrays, and the base64 index table is a plain native array keyed by
  ASCII code. Hostname and SAN names are lowercased by `str.lower`, which uses shell code for ASCII in
  bash 3.2 and sh; there is no local copy of the case conversion, and the clock comes from `time.now`
  rather than a direct `date` call.
- **The original array code is the fallback.** The fast point addition has no branch for adding a point
  to itself or to its negative; those cases make Z zero, which is detected at the end, and then the
  original array code (`__crypto_x509_ecdsa_verify*_slow`) decides. It does not happen for honest signatures, and
  the answer is the same either way. The fast code is also stricter in two places: r = 0 and public-key
  coordinates not below the prime are rejected outright.
- **The CA bundle is not decoded.** `__crypto_x509_pem_read` keeps each certificate's base64 text; to find an
  issuer, the wanted name is base64-encoded at the three possible alignments (`__crypto_x509_b64_needles`) and
  only certificates whose text contains one of them are decoded and parsed. Decoding all of a system
  bundle (over a hundred certificates) took about 4 s.
- lib/net/tls still checks the chain after the response is read (see its DESIGN.md); with these times that
  ordering is no longer forced by server timeouts.
- `TLS_DEBUG=1` prints the steps on stderr.


## zsh: verify.bash, adapted when it is loaded

`verify.zsh` does not repeat the 1900 lines of `verify.bash`: it sources it (zsh parses all of it),
then rewrites each `__crypto_x509_*` function from the text zsh made of it (`${functions[NAME]}`,
printed back in one canonical layout, which makes plain text substitution dependable), about 70 ms
at load. So `verify.bash` stays the one implementation, and a change to it reaches zsh by itself; a
change that brings in new bash-only syntax needs a rule in `__crypto_x509_zport`. The rules:

- **Namerefs** (54, all `local -n NAME=$K` at a function's top): NAME becomes a local copy of the
  caller's variable, an array when that variable is one (or, when it does not exist yet, when the
  body subscripts NAME or assigns it a list); the body is wrapped in `{ ... } always { ... }`, whose
  always block writes each copy back when it differs (on every way out, returns included). Writing
  back only what changed keeps an output that names one of the inputs right. A `"$K"` the body
  passes on becomes NAME, so the callee changes the copy: `ff_zt` passes its nameref's own name to
  `ff_op`, which appends to it, and with two separate copies that text was lost. The write-back uses
  `${(PA)NAME::=...}`, because `set -A` takes a first element `-1` (a NAF digit) for an option.
- **Options** in every function: `localoptions ksh_arrays sh_word_split c_precedences
  typeset_silent bash_rematch no_equals`, the bash semantics the code assumes.
- **Syntax**: `${!NAME}` and `${!4}` to `${(P)...}`, `${NAME,,}` to `${(L)NAME}`, `read -r -a` to
  `-A`, a space before a substring offset or length that starts with a letter (`${s: i:1}`: zsh would
  read `:i` as a modifier), `${x//#/y}` to `${x//\#/y}` (a leading `#` anchors in zsh), `"\$oct"`
  to `"\0$oct"` for printf `%b` (zsh reads octal escapes only with the 0), and an assignment in the
  middle of `?:` put in parentheses (`c ? (x = 1) : 1`; zsh's arithmetic will not parse it bare).
- **Generated expressions**: `((NAME))` becomes `__crypto_x509_zeval NAME`, which evaluates NAME's
  expression after grouping it in nested parentheses of 30 operands (`__crypto_x509_zgroup`; done
  once per expression, cached by its text in `__CRYPTO_X509_ZG`): a point doubling or an RSA
  multiplication is thousands of comma operands, and zsh evaluates only about 100 in one list. A
  bare expression name before a comma gets `0+`, as zsh would evaluate it last. The limb variables
  are `local -i`.

Times (zsh 5.9, Apple silicon): the test chain (one P-256 signature) about 0.45 s, against 0.35 s in
bash (the copies and the grouping cost more than zsh's faster arithmetic saves); the signature
vectors give the same answers in both shells.

Tests: `test/unit/crypto/x509` (certificates from `test/support/certs.sh`; they need openssl to be made;
`test/support/x509_vectors.txt` has fixed ECDSA and RSA signature vectors that need nothing). The whole
file runs under bash 3.2 and sh as well as bash 4.3+ and zsh; the signature vectors and the fast/slow
agreement check are the regression test for the port.
