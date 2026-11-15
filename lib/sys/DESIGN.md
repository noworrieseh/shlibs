# lib/sys: the machine

| function | meaning |
|---|---|
| `sys.os [OUTVAR]` | normalised OS name: `linux`, `macos`, `windows` (msys, cygwin, mingw), `bsd` (free, open, net, dragonfly), `solaris` (and illumos), `haiku`, or `unknown` (status 1) |
| `sys.archinfo` | load the read-only map `SYS_ARCHINFO` (lib/map) with the keys `name`, `bits`, `endian`, `distro` (the values of `sys.arch`, `sys.bits`, `sys.endian`, `sys.dist`) and `os` (`sys.os`); status 1 when any is `unknown` |
| `sys.archinfo KEY [OUTVAR]` | one value (KEY is `name`, `bits`, `endian` or `os`); status 1 when it is `unknown`, 2 for a bad OUTVAR |
| `sys.archinfo map MAPVAR` | copy `SYS_ARCHINFO` into a new, writable map MAPVAR (any name); status 1 when any value is `unknown`, 2 for a missing, bad or taken name |
| `sys.arch [OUTVAR]` | normalised architecture from `uname -m`: `amd64`, `arm64`, `386`, `armv7`, `ppc`, `ppc64`, `ppc64le`; any other name passes through unchanged (`riscv64`, `s390x`, ...); `unknown` (status 1) when uname gives nothing |
| `sys.bits [OUTVAR]` | word size: `64`, `32`, or `unknown` (status 1) |
| `sys.bit64` / `sys.bit32` | status 0 when `sys.bits` is 64 / 32, else 1; print nothing |
| `sys.endian [OUTVAR]` | byte order: `little`, `big`, or `unknown` (status 1) |
| `sys.little` / `sys.big` | status 0 when `sys.endian` is little / big, else 1; print nothing |
| `sys.nproc [OUTVAR]` | number of online CPUs; `1` with status 1 when no method works |
| `sys.hostname [OUTVAR]` | the host name as `uname -n` gives it: `$HOSTNAME` in bash and `$HOST` in zsh (no process), else `uname -n`; status 1 when it cannot be found |
| `sys.vendor [OUTVAR]` | hardware vendor in lower case: `apple` on macOS, else the DMI/SMBIOS system vendor (`dell inc.`, `lenovo`, `qemu`, ...); `unknown` (status 1) |
| `sys.dist [OUTVAR]` | Linux distribution name from `/etc/os-release`: `debian`, `ubuntu`, `linuxmint`, `fedora`, `redhat`, `centos`, `rocky`, `almalinux`, `arch`, `alpine`, or `linux` when unknown; status 0; 1 when not Linux or `/etc/os-release` unreadable; 2 for a bad OUTVAR name |

Every function except `sys.archinfo` and the predicates (`sys.bit64`, `sys.bit32`, `sys.little`, `sys.big`) prints its value, or stores it in OUTVAR. Status is 0 found,
1 not found, 2 for a bad OUTVAR name. `shlibs.import sys` imports them all (`__init__`).

## Files

One default file per function and no per-shell variants: the code is POSIX (no `local`, arrays or
`[[ ]]`) and shell-neutral, and its only cost is the processes it starts, which caching removes.
Internal names are prefixed (`__sys_os_n`, `__sys_arch_n`, ...), so nothing leaks into the caller's
namespace.

## Caching

None of these values changes while a shell runs, so each is worked out on the first call and kept.
`sys.os` reads `SYS_ARCHINFO` (below); `sys.nproc` and `sys.vendor` keep theirs in `__sys_<fn>_v` (status in `__sys_<fn>_rc`);
`unset __sys_<fn>_v` makes the next call look again. `sys.nproc` therefore does not see CPU hotplug
after its first call.

## Architecture: one read-only map, many readers

`lib/sys/archinfo` holds everything about the architecture: the three tables (`__sys_arch_norm`,
`__sys_bits_norm`, `__sys_endian_norm`), the `getconf` and `od` fallbacks, and the public map
`SYS_ARCHINFO` with the keys `name`, `bits`, `endian` and `os`, and the OS table (`__sys_os_norm`). `sys.archinfo` fills it on the first call (one
`uname -m`, plus `uname -s` where there is no `$OSTYPE`), makes it read-only with `map.readonly`, and returns at once after that (about 3-11 us).
The name `SYS_ARCHINFO` is reserved.

Every convenience function is `sys.archinfo KEY`: `sys.arch` is `sys.archinfo name "$1"`, `sys.os` is `sys.archinfo os "$1"`, `sys.bit64`
reads `sys.archinfo bits` into a variable and compares. Nothing copies the map unless asked to
(`sys.archinfo map MAPVAR`): callers and the convenience functions all read the same one, which is why it
is read-only. A write through `map.*`
(`set`, `delete`, `clear`, `undeclare`) returns 1 and changes nothing, in every shell; see
lib/map/DESIGN.md for what a direct write does.

The cost of a convenience call is `sys.archinfo` plus a `map.get` (measured on macOS): about 30 us in
bash 5.3 and zsh, 50-65 us in bash 3.2 and `sh` (emulated maps). The first call is about 2-3 ms, the
`uname` process. Importing any of these imports `lib/map`.

**Testing hook.** A read-only map cannot be reloaded or changed, so the tests set
`__sys_archinfo_rw=1` to keep it writable: then `__sys_archinfo_load RAW` reloads it from any
`uname -m` string, and `unset __sys_archinfo_ok` makes the next call look again. `archinfo.test.sh`
unsets the hook to test the read-only map. Each test runs in its own subshell.

## Sources

- `sys.os` (`sys.archinfo os`): `$OSTYPE` when it is set (bash, including its POSIX mode, and zsh), so no process; else
  `uname -s`. Both spellings go through `__sys_os_norm` (`Darwin` and `darwin26` both give `macos`).
  Anything else (AIX, ...) gives `unknown`: add names when there is a use for them.
- `sys.arch`: `uname -m` through `__sys_arch_norm`. The shells'
  `HOSTTYPE` and `MACHTYPE` are not used: they describe the shell's build, not the machine (Homebrew bash
  says `aarch64`, /bin/bash `arm64`, and zsh's `MACHTYPE` says `x86_64` on an arm64 Mac). zsh's `CPUTYPE`
  is correct but is also a common user variable (FreeBSD `make.conf`), so it is not trusted either.
  This is the kernel's view: an x86_64 process under Rosetta sees `amd64`, and Mac OS X on a G5 says
  `Power Macintosh`, which maps to `ppc` (its userland is 32-bit; `sysctl hw.cpu64bit_capable` tells a
  G5 apart if that is ever needed).
- `sys.bits`: classifies the `sys.arch` name in `__sys_bits_norm` (`amd64`, `arm64`, `aarch64*`,
  any `*64`, `s390x`, `alpha` are 64; `386`, `armv*`, `ppc`, `mips`, `s390`, `sparc`, ... are 32). A name it does not know (Solaris `i86pc`, `sun4u`) falls back to `getconf LONG_BIT` once.
  It is the kernel's view, like `sys.arch`: a 32-bit userland on a 64-bit Linux kernel gives 64, and
  Leopard on a G5 gives 32. `getconf LONG_BIT` is not used first because it gives the word size of the
  `getconf` binary (its ABI), not of the machine.
- `sys.bit64`, `sys.bit32`: when the word size is unknown both return 1, so `! sys.bit64` does
  not mean 32-bit.
- `sys.endian`: classifies the `sys.arch` name in `__sys_endian_norm`. Bi-endian
  CPUs say which order they run in through their `uname -m` suffix, so the explicit big-endian forms
  (`*_be`, `*eb`, `armv*b`) are matched before the little-endian ones (`*le`, `*el`, `armv*`):
  `aarch64_be`, `armeb`, `mipseb` are big; `ppc64le`, `mipsel`, `armv7l` are little; plain `ppc`,
  `ppc64`, `s390x`, `sparc*`, `mips`, `m68k` are big. A name it does not know falls back to
  `printf '\001\000' | od -An -tx2` once: `od -t x2` reads the two bytes in native order, giving
  `0001` on a little-endian machine and `0100` on a big-endian one. There is no `getconf` name for
  byte order. Unlike word size, byte order is the same for the kernel and the userland.
- `sys.little`, `sys.big`: like the word-size predicates, both return 1 when the
  byte order is unknown.
- `sys.nproc`: `getconf _NPROCESSORS_ONLN`, `nproc`, `sysctl -n hw.ncpu`, then `grep -c '^processor'
  /proc/cpuinfo`. The first answer that is a positive number wins: a tool can exist and still fail
  (`getconf` exits 64 for a name it does not know). `nproc` honours CPU affinity and `getconf` does
  not, so in a CPU-limited Linux container they can differ; `getconf` comes first and wins there.
- `sys.vendor`: `apple` when the OS is Darwin (from `$OSTYPE` or `uname -s`); else
  `/sys/class/dmi/id/sys_vendor`, then `board_vendor`, read with the `read` builtin (world-readable,
  no root, no process); else `dmidecode -s system-manufacturer` when root (skipping its `# ...`
  notice lines); else `kenv -q smbios.system.maker` (FreeBSD). `str.lower` lowercases it (no
  process for ASCII; it used to be `tr`), only when the value has capitals. A virtual machine reports its hypervisor's DMI vendor (`qemu`, `vmware, inc.`, ...);
  telling whether you are in a VM would be a separate function (`sys.virt`).

## Tests

`test/unit/sys/*.test.sh`, all shells. The normalisers are tested from tables of real `uname -m` and
`$OSTYPE` strings (including `Power Macintosh`, MINGW, DragonFly) and of architecture names, so every
mapping is checked on any host; `archinfo.test.sh` checks whole rows (name, bits, endian) through
`__sys_archinfo_load RAW`. `nproc.test.sh` replaces `getconf` with a failing function to check the
fall-through, and `endian.test.sh` checks the table against the real `od` and replaces `od` to test the
fallback. The tests that plant a value use `map.set SYS_ARCHINFO KEY VALUE` (with the testing hook),
and call `map.get MAP KEY`, not `MAP.get`: an alias made at run time does not exist in a function
parsed before it.
Each function has a cached `test_perf`; those that start a process also have `test_perf_first_call`.
