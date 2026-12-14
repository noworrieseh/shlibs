# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.base

# bash 3.2's portable crypto path can spend long enough verifying a certificate
# for a peer to close the idle TLS connection. Overlap verification with the
# first exchange and wait for it before returning a verified response.
if shlibs.bashbefore 4 0; then
    __net_http_requests_tls_async_verify=1
fi
