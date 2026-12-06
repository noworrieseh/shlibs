# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# env.islogin for zsh: see the default.
__env_islogin() {
    [[ -o login ]]
}
