# shlibs

A standard library of shell functions that hides the differences between shells.

Scripts call functions like `str.trim`, `data.map.get`, `fs.path.abspath` and `json.get`, and the same
code runs the same way in bash, zsh, POSIX sh and ksh. Each function has a portable implementation that
works everywhere. Where it's faster, or where a shell needs different syntax, a shell-specific version
replaces it.

```sh
. shlibs
shlibs.import data.map str.trim

data.map.local opts
data.map.set opts name "  world  "
data.map.get opts name name
str.trim "$name" name
echo "hello $name"
```

## Highlights

- **TLS 1.3.** `net.tls` is a TLS 1.3 client written in shell, built on the `crypto` library (SHA-2, HKDF,
  AES-GCM, X25519, ECDSA and RSA signature checks, X.509 certificates).
- **HTTP/1.1 client.** `net.http` is modeled on Python's requests: URLs, cookies, redirects, proxies and
  connection reuse.
- **`curl` and `wget` with certificate validation.** `cmd.curl` and `cmd.wget` are pure shell versions that
  follow the real commands' options and exit statuses, and they validate server certificates.
- **docopt.** Parse arguments from a usage text with `docopt`, which follows docopt-ng rules.
- **Iterators.** Walk arrays, maps, sequences and docopt results with iterators.
- **Data structures.** `data.array`, `data.map` and `json` give every shell the same arrays, maps and
  nested JSON documents, with jq-like paths for JSON.
- **Standalone export.** `shlibs export` bundles a tool such as `curl`, with everything it uses, into one
  script that runs without shlibs installed.

Every feature works in every supported shell, POSIX sh included.

## Notes

- This project is an attempt to build a reliable API library for shell scripts, instead of crafting ad hoc interfaces to external tools. I have had many experiences of trying to bend a tool to my will.
- Shell scripts are slow by nature. The library addresses many of the traditional bottlenecks, like subshells. External tools are only used when necessary.
- API namespace still in flux.
- Why curl in shell? I work on a number of retro boxes with non-functional TLS. Instead of installing third-party compiled toolsets, it is useful to use existing shells.
- Tools like curl, and wget are regular parts of shell scripts, and it is powerful to have direct access to functionality like an HTTP client with session management.

## Supported shells

| Shell | Versions |
|---|---|
| bash | 3.2 (macOS `/bin/bash`) through 5.x |
| zsh | 5.9 |
| POSIX sh | dash, and bash in `--posix` mode |
| ksh | ksh93 (93u+). Every library is supported, `shlibs export` included; the few tests that cannot apply are explained in [SHELLS.md](SHELLS.md) |

Every library runs in bash 4.3+, bash 3.2, zsh, dash and ksh93, and the test suite runs in each of them.

## Getting started

Clone the repository and install it:

```sh
git clone https://github.com/noworrieseh/shlibs.git
cd shlibs && ./install.sh             # into ~/.local, or /usr/local as root; --prefix DIR for elsewhere
```

`install.sh` installs from the tree it is in; nothing is downloaded. It puts the library in
`PREFIX/share/shlibs/VERSION` and links `PREFIX/bin/shlibs` to it, so with `PREFIX/bin` on `PATH` a script
loads it with `. shlibs` in every shell, dash included. `./install.sh --uninstall` removes it; `--help` shows
the rest.

```sh
#!/usr/bin/env bash
. shlibs
shlibs.import data.map str.trim version fs.path.abspath   # every import first

main() {
    local name dir
    data.map.local opts                  # a map local to main
    data.map.set opts name "  world  "
    data.map.get opts name name          # last argument: the variable to store the result in
    str.trim "$name" name
    fs.path.abspath . dir
    printf 'hello %s from %s in %s\n' "$name" "$SHLIBS_SHELL" "$dir"
}

main "$@"
```

Or let shlibs run the script, with the library already loaded:

```sh
#!/usr/bin/env shlibs
shlibs.import str.upper
str.upper "hello $1"
```

Shlibs also works from a checkout without installing: source `shlibs` by its path. bash, zsh and ksh find
the library next to the script. dash can't tell where a sourced file lives, so a dash script sets
`SHLIBS_SRC` to the path of `shlibs` before sourcing it from a checkout.

For a one-off command, `shlibs -c` runs code with every function it names already imported:

```sh
shlibs -c 'sys.os; str.upper hello'
```

### Things to know

- **Import at the top.** Public names such as `str.trim` are aliases, and the shell expands an alias
  only in code it reads after the alias exists. Put every `shlibs.import` before the code that uses it,
  including before function definitions.
- **Results go into variables.** Most functions take an optional output variable as their last
  argument, like `read` or `printf -v`. Without it they print the result. Passing a variable avoids the
  subshell that `$(fn)` costs (about 750 µs, against a few µs).
- **Status 2 means misuse.** A bad variable name, an unsupported option, or an operation on the wrong
  kind of object (such as a map function given something that isn't a map) returns status 2.
- **Arrays and maps go through the library.** Portable code uses `data.array.*` and `data.map.*` instead
  of the shell's own array syntax, because that syntax differs between shells and POSIX sh has none.

[GUIDE.md](GUIDE.md) covers writing shlibs scripts and modules in full.

## Libraries

Each library has a `DESIGN.md` in its directory under `lib/` with its functions, data representation
and per-shell details.

| Library | What it covers |
|---|---|
| `shlibs` | The loader: `shlibs.import`, `shlibs.printf` and other core functions |
| `shell` | Shell information and helpers, including `shell.retvar` |
| `data.array`, `data.map` | Indexed and associative arrays that work in every shell |
| `data.bytes`, `data.list`, `data.sequence` | Byte arrays (hex, Base64, pack/unpack), Lisp-style lists, integer sequences |
| `str` | String functions, for ASCII and UTF-8 text |
| `regex` | POSIX extended regular expressions |
| `json` | Parse, query, modify and write JSON documents with jq-like paths |
| `fs.file`, `fs.path`, `fs.pathlist` | File operations, path strings, `PATH`-style lists |
| `io` | File descriptors, reads, copies and chunked processing |
| `docopt` | Argument parsing from a docopt usage text (docopt-ng rules) |
| `log` | Leveled logging to configurable loggers, set up by `SHLIBS_LOG` |
| `time` | Dates and times, including timestamps without starting a process |
| `env`, `sys` | Environment variables and `.env` files; the machine, OS and shell |
| `rand` | Pseudo-random numbers |
| `m` | Exact decimals, arbitrary-size integers, fixed-width i8–u64 and IEEE 754 floats |
| `validate` | Checks for IP addresses, DNS names, email, URLs, UUIDs, numbers and more |
| `version` | Version numbers: compare, npm-style ranges, bump, sort, extract from `--version` output |
| `crypto` | SHA-2, HMAC, HKDF, AES-GCM, X25519, ECDSA and RSA signature checks, X.509 certificates |
| `net.tcp`, `net.tls` | TCP connections and a TLS 1.3 client written in shell |
| `net.http` | An HTTP/1.1 client modeled on Python's requests, URLs, cookies, redirects, proxies, crawling |
| `html` | Link extraction for crawlers |
| `cmd` | Pure shell versions of standard commands with their own options: `cat`, `wc`, `head`, `tail`, `grep`, `which`, `curl`, `wget` and more |

## The `shlibs` command

Run directly, `shlibs` is also a command-line tool:

```
shlibs -V                                print the version
shlibs -c <script>                       run code with its functions imported
shlibs export <source> <shell> <file>    bundle a script or module and everything it uses into one standalone file
shlibs list | info <name> | help <package>
```

`shlibs -h` shows every command and option.

## Tests

```sh
test/run.sh                    # every test in every shell of test/shells.conf
test/run.sh data.map           # one library
test/run.sh str.trim           # one function
test/run.sh -s "bash zsh"      # chosen shells
test/run.sh -X cmd.curl        # leave out tests that match
```

Every module also has performance tests with time budgets. `test/run.sh -p 4` loosens them on a slow
machine, and `-P` skips them.

## Documentation

- [GUIDE.md](GUIDE.md): writing shlibs scripts and modules
- [SHELLS.md](SHELLS.md): differences between the supported shells, and how shlibs handles them
- `lib/<library>/DESIGN.md`: one per library

## License

MIT. See [LICENSE](LICENSE).
