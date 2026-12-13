# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See available.  ksh93 runs the shell TLS engine (session.ksh) over its own /dev/tcp, as bash does.
__net_tls_available() { return 0; }
