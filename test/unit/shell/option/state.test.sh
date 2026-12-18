# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.option.state
# import: shell.option.names
# import: data.map.global
# import: data.map.get
# import: data.map.keys
# import: data.map.has
# import: data.map.set
# import: data.array.global
# import: data.array.length

test_tracks_the_enabled_state() {
    data.map.global M
    case $TEST_SHELL in
        zsh)
            unsetopt extendedglob
            shell.option.state M
            data.map.get M extendedglob v
            assert_eq off "$v"
            setopt extendedglob
            shell.option.state M
            data.map.get M extendedglob v
            assert_eq on "$v"
            ;;
        dash|ksh)
            set +o notify
            shell.option.state M
            data.map.get M notify v
            assert_eq off "$v"
            set -o notify
            shell.option.state M
            data.map.get M notify v
            assert_eq on "$v"
            set +o notify
            ;;
        *)
            shopt -u extglob
            shell.option.state M
            data.map.get M extglob v
            assert_eq off "$v"
            shopt -s extglob
            shell.option.state M
            data.map.get M extglob v
            assert_eq on "$v"
            ;;
    esac
}

test_same_names_as_names() {
    data.array.global A
    data.array.global B
    data.map.global M
    shell.option.names A
    shell.option.state M
    data.map.keys M B
    data.array.length A na
    data.array.length B nb
    assert_eq "$na" "$nb"
}

test_replaces_the_maps_old_contents() {
    data.map.global M
    data.map.set M not-an-option on
    shell.option.state M
    assert_rc 1 "data.map.has M not-an-option"
}

test_bad_map_name() {
    assert_rc 2 "shell.option.state 'bad name'"
    assert_rc 2 "shell.option.state no_such_map_xyz"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.map.global M
    # One data.map.set per option, so the cost follows the shell's option count; bash3's map is the
    # portable emulation (about 14 ms a call here), the native ones 1 to 7 ms.
    case $TEST_SHELL in
        bash3) _b=60000 ;;
        zsh) _b=30000 ;;
        bash) _b=25000 ;;
        dash) _b=10000 ;;
        *) _b=5000 ;;
    esac
    assert_perf "$_b" 10 'shell.option.state M'
}
