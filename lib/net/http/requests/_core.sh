# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.base

# The pure-shell certificate check can outlast a peer's idle timeout. Overlap
# it with the first exchange and wait before returning a verified response.
__net_http_requests_tls_async_verify=1
# A large handshake flight can also outlast some peers before verification
# starts; retry only that pre-request failure with the external TLS engine.
__net_http_requests_tls_fallback_ext=1
