<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/sys: the machine

| function | meaning |
|---|---|
| `sys.os [OUTVAR]` | normalised OS name: `linux`, `macos`, `windows` (msys, cygwin, mingw), `bsd` (free, open, net, dragonfly), `solaris` (and illumos), `haiku`, or `unknown` (status 1) |
| `sys.hostname [OUTVAR]` | `$HOSTNAME` in bash and `$HOST` in zsh (no process), else `uname -n`; status 1 when it cannot be found |
| `sys.nproc [OUTVAR]` | number of online CPUs; `1` with status 1 when no method works |
| `sys.distro [OUTVAR]` | Linux distribution name from `/etc/os-release`: `debian`, `ubuntu`, `linuxmint`, `fedora`, `redhat`, `centos`, `rocky`, `almalinux`, `arch`, `alpine`, or `linux` when unknown; status 1 when not Linux or `/etc/os-release` unreadable; 2 for a bad OUTVAR name |
| `sys.vendor [OUTVAR]` | hardware vendor in lower case: `apple` on macOS, else the DMI/SMBIOS system vendor (`dell inc.`, `lenovo`, `qemu`, ...); `unknown` (status 1) |
| `sys.arch.info` | load the read-only map `SYS_ARCHINFO` (lib/data/map) with the keys `name`, `bits`, `endian`, `distro` (the values of `sys.arch.name`, `sys.arch.bits`, `sys.arch.endian`, `sys.distro`) and `os` (`sys.os`); status 1 when any of `name`, `bits`, `endian` or `os` is `unknown` |
| `sys.arch.info KEY [OUTVAR]` | one value (KEY is `name`, `bits`, `endian`, `distro` or `os`); status 1 when it is `unknown`, 2 for a bad OUTVAR |
| `sys.arch.info map MAPVAR` | copy `SYS_ARCHINFO` into a new, writable map MAPVAR (any name); status 1 when any of `name`, `bits`, `endian` or `os` is `unknown`, 2 for a missing, bad or taken name |
| `sys.arch.name [OUTVAR]` | normalised architecture from `uname -m`: `amd64`, `arm64`, `386`, `armv7`, `ppc`, `ppc64`, `ppc64le`; any other name passes through unchanged (`riscv64`, `s390x`, ...); `unknown` (status 1) when uname gives nothing |
| `sys.arch.bits [OUTVAR]` | word size: `64`, `32`, or `unknown` (status 1) |
| `sys.arch.is64` / `sys.arch.is32` | status 0 when `sys.arch.bits` is 64 / 32, else 1; print nothing |
| `sys.arch.endian [OUTVAR]` | byte order: `little`, `big`, or `unknown` (status 1) |
| `sys.arch.little` / `sys.arch.big` | status 0 when `sys.arch.endian` is little / big, else 1; print nothing |

Every value function except `sys.arch.info` prints its value, or stores it in OUTVAR. Status is 0 found,
1 not found (or unknown / not applicable), 2 for a bad OUTVAR name or usage. `shlibs.import sys` imports the
top-level modules; `shlibs.import sys.arch` imports `sys.arch.info` and the arch convenience functions.

## Files

```
lib/sys/
  __init__        imports sys.os, sys.arch, sys.nproc, sys.hostname, sys.vendor, sys.distro
  os              sys.os
  hostname        sys.hostname, with the uname -n fallback and its shared helper
  hostname.bash   sys.hostname from $HOSTNAME, no process
  hostname.zsh    sys.hostname from $HOST, no process
  hostname.ksh    sys.hostname: uname -n once, kept in __sys_hostname_ksh (ksh93 has no such variable)
  nproc           sys.nproc
  vendor          sys.vendor
  distro          sys.distro
  arch/
    __init__      imports sys.arch.info and the convenience functions
    info          sys.arch.info and the shared architecture/OS/distro detection state
    name          sys.arch.name
    bits          sys.arch.bits
    endian        sys.arch.endian
    is64          sys.arch.is64
    is32          sys.arch.is32
    little        sys.arch.little
    big           sys.arch.big
```

One default file per function, with three exceptions: `hostname.bash` and `hostname.zsh` source the
default for the fallback and then read the shell's own host-name variable instead of starting
`uname`; `hostname.ksh` sources it too and keeps the first answer, as the shells' variables are set
once when they start. The defaults are POSIX (no `local`, arrays or `[[ ]]`) and shell-neutral; their only cost is
the processes they start, which caching removes. Internal names are prefixed (`__sys_os_n`,
`__sys_arch_n`, `__sys_arch_info_*`, `__sys_hostname_uname`, ...), so nothing leaks into the caller's
namespace.

## Caching

None of these values changes while a shell runs, so each is worked out on the first call and kept.
`sys.os` and `sys.distro` read `SYS_ARCHINFO` (below); `sys.nproc` and `sys.vendor` keep theirs in
`__sys_<fn>_v` (status in `__sys_<fn>_rc`); `unset __sys_<fn>_v` makes the next call look again.
`sys.nproc` therefore does not see CPU hotplug after its first call.

## Architecture: one read-only map, many readers

`lib/sys/arch/info` holds everything about the architecture and OS: the normalisation tables
(`__sys_os_norm`, `__sys_arch_norm`, `__sys_bits_norm`, `__sys_endian_norm`, `__sys_distro_norm`), the
`getconf` and `od` fallbacks, and the public map `SYS_ARCHINFO` with the keys `name`, `bits`, `endian`,
`distro` and `os`. `sys.arch.info` fills it on the first call (one `uname -m`, plus `uname -s` where there
is no `$OSTYPE`), makes it read-only with `data.map.readonly`, and returns at once after that. The name
`SYS_ARCHINFO` is reserved.

Every convenience function is `sys.arch.info KEY`: `sys.arch.name` is `sys.arch.info name "$1"`, `sys.os`
is `sys.arch.info os "$1"`, `sys.arch.is64` reads `sys.arch.info bits` into a variable and compares.
Nothing copies the map unless asked to (`sys.arch.info map MAPVAR`): callers and the convenience functions
all read the same one, which is why it is read-only. A write through `data.map.*` (`set`, `delete`, `clear`,
`undeclare`) returns 1 and changes nothing, in every shell.

Importing any of these imports `data.map`.

**Testing hook.** A read-only map cannot be reloaded or changed, so the tests set `__sys_arch_info_rw=1`
to keep it writable: then `__sys_arch_info_load RAW [OSRAW]` reloads it from any `uname -m`/OS string, and
`unset __sys_arch_info_ok` makes the next call look again. `arch/info.test.sh` unsets the hook to test the
read-only data.map. Each test runs in its own subshell.

## Sources

- `sys.os` (`sys.arch.info os`): `$OSTYPE` when it is set (bash, including its POSIX mode, and zsh), so no
  process; else `uname -s`. Both spellings go through `__sys_os_norm`.
- `sys.hostname`: `$HOSTNAME` in bash and `$HOST` in zsh, so no process; an empty variable falls back to
  `uname -n` through `__sys_hostname_uname`. The `dash` default always runs `uname -n`. The shell variable
  can differ from the system name (`$HOSTNAME` is often the short name where `uname -n` is the FQDN).
- `sys.arch.name`: `uname -m` through `__sys_arch_norm`. This is the kernel's view: an x86_64 process under
  Rosetta sees `amd64`, and Mac OS X on a G5 says `Power Macintosh`, which maps to `ppc`.
- `sys.arch.bits`: classifies the `sys.arch.name` in `__sys_bits_norm`; a name it does not know falls back
  to `getconf LONG_BIT` once. It is the kernel's view, like `sys.arch.name`.
- `sys.arch.is64`, `sys.arch.is32`: when the word size is unknown both return 1.
- `sys.arch.endian`: classifies the `sys.arch.name` in `__sys_endian_norm`; a name it does not know falls
  back to `ext.sys.endian` (`printf '\001\000' | od -An -tx2`) once.
- `sys.arch.little`, `sys.arch.big`: both return 1 when the byte order is unknown.
- `sys.nproc`: `getconf _NPROCESSORS_ONLN`, `nproc`, `sysctl -n hw.ncpu`, then `grep -c '^processor' /proc/cpuinfo`.
- `sys.vendor`: `apple` when the OS is Darwin; else `/sys/class/dmi/id/sys_vendor`, then `board_vendor`; else
  `dmidecode -s system-manufacturer` when root; else `kenv -q smbios.system.maker` (FreeBSD).
- `sys.distro`: the `ID`/`ID_LIKE` fields of `/etc/os-release`, normalised to known names or `linux`.

## Tests

`test/unit/sys/*.test.sh` and `test/unit/sys/arch/*.test.sh`, all shells; the `dash` target runs `/bin/dash`
against the defaults. The normalisers are tested from
tables of real strings; `arch/info.test.sh` checks whole rows through `__sys_arch_info_load RAW [OSRAW]`.
Tests that plant a value use `data.map.set SYS_ARCHINFO KEY VALUE` (with the testing hook), and call `data.map.get
MAP KEY`, not `MAP.get`. Each function has a cached `test_perf`; those that start a process also have
`test_perf_first_call`. `hostname.test.sh` compares against the shell variable where one is used and
against `uname -n` in `dash`: about 22-33 us in bash/bash3/zsh, so the budget is 50 us there, and about
2.4 ms in `dash`, whose budget is 10000 us.
