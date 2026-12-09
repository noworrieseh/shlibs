# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See set_fast.  ksh93: one eval, nothing checked.
__data_array_set_fast() {
    eval "$1[\$2]=\$3"
}
