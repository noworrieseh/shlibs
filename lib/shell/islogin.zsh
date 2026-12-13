# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# shell.islogin for zsh: see the default.
__shell_islogin() {
    [[ -o login ]]
}
