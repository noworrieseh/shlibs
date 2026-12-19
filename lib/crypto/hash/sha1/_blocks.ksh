# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base dash

# ksh93 runs the POSIX sh file: its arithmetic is exact only below 2^53, and the sh code keeps every
# word in 32 bits, with the rotations of crypto._expr (_expr.ksh: no doubled words).
