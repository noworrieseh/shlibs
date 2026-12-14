# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.base

# ksh93's pure-shell certificate-chain check takes long enough for some servers
# to close an idle TLS connection. _core overlaps it with the first request
# and waits for the result before returning a verified response.
__net_http_requests_tls_async_verify=1
