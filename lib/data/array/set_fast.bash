# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.set_fast NAME INDEX VALUE (see set_fast).  bash 3.2 on: one eval, no checks.
__data_array_set_fast() {
    eval "$1[\$2]=\$3"
}
