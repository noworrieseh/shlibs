# lib/sys: the machine

| function | meaning |
|---|---|
| `sys.os` | normalised OS name from `uname -s`: `linux`, `macos`, `windows` (msys, cygwin, mingw), `bsd` (free, open, net), or `unknown` |
| `sys.arch` | normalised architecture from `uname -m`: `amd64`, `arm64`, `386`, `armv7`, ... |
| `sys.nproc` | number of online CPUs: `getconf _NPROCESSORS_ONLN`, then `nproc`, then `sysctl -n hw.ncpu` |
| `sys.vendor` | hardware vendor in lower case: `apple` on macOS, `dmidecode` when root, else `/sys/class/dmi/id/sys_vendor` |

All are portable POSIX shell (they only run `uname`, `getconf`, `nproc`, `sysctl`, `tr`), so there are
no per-shell variants. They run a process each; cache the result if you need it often.

## Known bugs (marked `xfail_on` in test/unit/sys)

- `sys/arch` has a stray quote in `uname -m'`, so the file does not parse: `sys.arch` does not work.
- `sys/vendor` defines `__os_vendor` instead of `__sys_vendor`, so the `sys.vendor` alias points at
  nothing.

The two files also use unprefixed globals (`RAW_OS`, `OS`, `RAW_ARCH`, `ARCH`) that leak into the caller.
