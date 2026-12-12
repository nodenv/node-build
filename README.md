# node-build

Download, compile, and install Node on Unix-like systems.

[![Tests](https://img.shields.io/github/actions/workflow/status/nodenv/node-build/test.yml?label=tests&logo=github)](https://github.com/nodenv/node-build/actions/workflows/test.yml)
[![Latest GitHub Release](https://img.shields.io/github/v/release/nodenv/node-build?label=github&logo=github&sort=semver)](https://github.com/nodenv/node-build/releases/latest)
[![Latest Homebrew Release](https://img.shields.io/homebrew/v/node-build?logo=homebrew&logoColor=white)](https://formulae.brew.sh/formula/node-build)
[![Latest npm Release](https://img.shields.io/npm/v/@nodenv/node-build?logo=npm&logoColor=white)](https://www.npmjs.com/package/@nodenv/node-build/v/latest)

node-build is a command-line tool that simplifies installation of any Node version from source or precompiled binary on Unix-like systems.

It is available as a plugin for [nodenv][] as the `nodenv install` command, or as a standalone program as the `node-build` command.

<!-- toc -->

- [Installation](#installation)
  - [Homebrew package manager](#homebrew-package-manager)
  - [Clone as nodenv plugin using Git](#clone-as-nodenv-plugin-using-git)
  - [Install manually as a standalone program](#install-manually-as-a-standalone-program)
- [Usage](#usage)
  - [Basic Usage](#basic-usage)
  - [Advanced Usage](#advanced-usage)
    - [Binaries](#binaries)
    - [Custom Build Definitions](#custom-build-definitions)
    - [Custom Build Configuration](#custom-build-configuration)
    - [Applying Patches](#applying-patches)
    - [Checksum Verification](#checksum-verification)
    - [Package Mirrors](#package-mirrors)
    - [Keeping the build directory after installation](#keeping-the-build-directory-after-installation)
    - [Retry installation without v/node-/node-v prefix](#retry-installation-without-vnode-node-v-prefix)
- [Getting Help](#getting-help)
- [Credits](#credits)

<!-- tocstop -->

## Installation

### Homebrew package manager

```sh
brew install node-build
```

Upgrade with:

```sh
brew upgrade node-build
```

### Clone as nodenv plugin using Git

```sh
git clone https://github.com/nodenv/node-build.git "$(nodenv root)"/plugins/node-build
```

Upgrade with:

```sh
git -C "$(nodenv root)"/plugins/node-build pull
```

### Install manually as a standalone program

First, download a tarball from the [latest release](https://github.com/nodenv/node-build/releases/latest). Then:

```sh
tar -xzf node-build-*.tar.gz
PREFIX=/usr/local ./node-build-*/install.sh
```

## Usage

### Basic Usage

```sh
# As a standalone program
$ node-build --list                         # lists latest stable releases for each Node
$ node-build --definitions                  # lists all definitions, including outdated ones
$ node-build 10.13.0 ~/.nodes/node-10.13.0  # installs Node 10.13.0 to ~/.nodes/node-10.13.0
$ node-build -d node-10.13.0 ~/.nodes       # alternate form for the previous example
$ node-build -d node-22 ~/.nodes            # installs latest Node 22.x

# As a nodenv plugin
$ nodenv install 10.13.0  # installs Node 10.13.0 to ~/.nodenv/versions/10.13.0
$ nodenv install 22       # installs latest Node 22.x
```

> [!WARNING]
> node-build mostly does not verify that system dependencies are present before downloading and attempting to compile Node from source. Please ensure that [all requisite libraries][build-env] such as build tools and development headers are already present on your system.

Firstly, if a precompiled binary exists for your platform, node-build downloads and installs it.
Otherwise it will build node from source.
Basically, what node-build does when installing a Node version is this:

- Downloads an official tarball of Node source code;
- Extracts the archive into a temporary directory on your system;
- Executes `./configure --prefix=/path/to/destination` in the source code;
- Runs `make install` to compile Node;
- Verifies that the installed Node is functional.

### Node versions

When listing "latest" Node versions, such as in `node-build --list` output, node-build only knows of Node versions that are bundled with this project. That means that when a new Node version comes out, node-build will not know about it immediately— you will have to upgrade node-build before you can use it to install the new Node version. This is because node-build bundles [definition files](#custom-build-definitions) for each individual Node version.

If it's important to you to install new Node versions without upgrading node-build, check out the [node-build-update-defs][] plugin, which generates build definitions for the latest releases from nodejs.org.

### Node implementations

node-build ships with definitions for the following Node implementations, denoted by version prefixes in the `node-build --list` output:

- [Node.js][]: listed in node-build as unprefixed version numbers in the `X.Y.Z` format. This is the main Node implementation that most people use. node-build allows adding the `node-` prefix to Node.js version numbers for compatibility with other version managers.

- `iojs`: [io.js][] is the fork of Node.js that merged back into Node.js 4.

- `chakracore`: Node.js running on Microsoft's [ChakraCore][] JavaScript engine.

- `graal+ce`: [GraalVM][] Community Edition, which includes a Node.js runtime.

### Advanced Usage

#### Binaries

By default, node-build will attempt to match one of the precompiled binaries
to your platform. If there is a binary for your platform, it will install it
instead of compiling from source. To force compilation, pass the `-c` or
`--compile` flag.

#### Custom Build Definitions

To install a version of Node that is not available in node-build, you can specify the path to a custom build definition file in place of a Node version number.

```sh
# As a standalone program
$ node-build -d /path/to/22-custom /opt/nodes  # installs to /opt/nodes/22-custom

# As a nodenv plugin
$ nodenv install /path/to/22-custom            # installs to $(nodenv root)/versions/22-custom
```

You can also provide a _directory_ of custom build definition files.
The path(s) will be searched along with node-build's bundled `share/node-build/` directory.
(Perhaps a collection of 3rd-party build definitions published as a git repo,
or an organization's custom build definitions distributed in-house.)

```sh
# As a standalone program
$ NODE_BUILD_DEFINITIONS=/path/to/custom/defs node-build --definitions            # lists all available versions of Node, including custom defs
$ NODE_BUILD_DEFINITIONS=/path/to/custom/defs node-build -d 23-custom /opt/nodes  # installs to /opt/nodes/23-custom

# As a nodenv plugin
$ NODE_BUILD_DEFINITIONS=/path/to/custom/defs nodenv install --list               # lists all available versions of Node, including custom defs
$ NODE_BUILD_DEFINITIONS=/path/to/custom/defs nodenv install 23-custom            # installs to $(nodenv root)/versions/23-custom
```

Check out [default build definitions][definitions] as examples on how to write definition files.

##### Generating Latest-Release Build Definitions

Additionally, check out the [node-build-update-defs][] plugin.
It generates the standard build definitions for releases available from nodejs.org.
This allows you to install node versions as soon as they are available from nodejs.org,
without waiting for node-build itself to provide them. Once installed:

```shell
nodenv update-version-defs
```

#### Custom Build Configuration

The build process may be configured through the following environment variables:

| Variable                        | Function                                                                                          |
| ------------------------------- | ------------------------------------------------------------------------------------------------- |
| `TMPDIR`                        | Where temporary files are stored.                                                                 |
| `NODE_BUILD_BUILD_PATH`         | Where sources are downloaded and built. (Default: a timestamped subdirectory of `TMPDIR`)         |
| `NODE_BUILD_CACHE_PATH`         | Where to cache downloaded package files. (Default: `~/.nodenv/cache` if invoked as nodenv plugin) |
| `NODE_BUILD_HTTP_CLIENT`        | One of `aria2c`, `curl`, or `wget` to use for downloading. (Default: first one found in PATH)     |
| `NODE_BUILD_ARIA2_OPTS`         | Additional options to pass to `aria2c` for downloading.                                           |
| `NODE_BUILD_CURL_OPTS`          | Additional options to pass to `curl` for downloading.                                             |
| `NODE_BUILD_WGET_OPTS`          | Additional options to pass to `wget` for downloading.                                             |
| `NODE_BUILD_MIRROR_CMD`         | A command to construct the package mirror URL.                                                    |
| `NODE_BUILD_MIRROR_URL`         | Custom mirror URL root.                                                                           |
| `NODE_BUILD_MIRROR_PACKAGE_URL` | Custom complete mirror URL (e.g. `http://mirror.example.com/package-1.0.0.tar.gz`).               |
| `NODE_BUILD_SKIP_MIRROR`        | Bypass the download mirror and fetch all package files from their original URLs.                  |
| `NODE_BUILD_TARBALL_OVERRIDE`   | Override the URL to fetch the node tarball from, optionally followed by `#checksum`.              |
| `NODE_BUILD_DEFINITIONS`        | Colon-separated list of paths to search for build definition files.                               |
| `NODE_BUILD_ROOT`               | The path prefix to search for build definitions files. _Deprecated:_ use `NODE_BUILD_DEFINITIONS` |
| `CC`                            | Path to the C compiler.                                                                           |
| `NODE_CFLAGS`                   | Additional `CFLAGS` for C files: Node's bundled C dependencies (_e.g.,_ libuv, OpenSSL).          |
| `NODE_CXXFLAGS`                 | Additional `CXXFLAGS` for C++ files: Node itself and V8 (_e.g.,_ to override `-O3`).              |
| `CONFIGURE_OPTS`                | Additional `./configure` options.                                                                 |
| `MAKE`                          | Custom `make` command (_e.g.,_ `gmake`).                                                          |
| `MAKE_OPTS` / `MAKEOPTS`        | Additional `make` options.                                                                        |
| `MAKE_INSTALL_OPTS`             | Additional `make install` options.                                                                |
| `NODE_CONFIGURE_OPTS`           | Additional `./configure` options (applies only to Node source).                                   |
| `NODE_MAKE_OPTS`                | Additional `make` options (applies only to Node source).                                          |
| `NODE_MAKE_INSTALL_OPTS`        | Additional `make install` options (applies only to Node source).                                  |
| `NO_COLOR`                      | Disable ANSI colors in output. The default is to use colors for output connected to a terminal.   |
| `CLICOLOR_FORCE`                | Use ANSI colors in output even when not connected to a terminal.                                  |
| `NODE_REPO`                     | The URL of the git repository to use when building `node-dev`                                     |
| `NODE_REF`                      | The git branch (or revision) to use when building `node-dev`, e.g. `some-branch@af12decf`         |

#### Applying Patches

Both `nodenv install` and `node-build` commands support the `-p/--patch` flag to apply a patch to the Node source code before building. Patches are read from standard input:

```sh
# applying a single patch
$ nodenv install --patch 11.1.0 < /path/to/node.patch

# applying a patch from HTTP
$ nodenv install --patch 11.1.0 < <(curl -sSL http://git.io/node.patch)

# applying multiple patches
$ cat fix1.patch fix2.patch | nodenv install --patch 11.1.0
```

#### Checksum Verification

All Node definition files bundled with node-build include checksums for packages, meaning that all externally downloaded packages are automatically checked for integrity after fetching.

See the next section for more information on how to author checksums.

#### Package Mirrors

To speed up downloads, node-build can fetch package files from a mirror.
To benefit from this, the packages must specify their checksum:

```sh
# example:
install_package "node-v12.0.0" "https://nodejs.org/dist/v12.0.0/node-v12.0.0.tar.gz#<SHA2>"
```

node-build will first try to fetch this package from the mirror, by replacing
`https://nodejs.org/dist` in the package URL with `$NODE_BUILD_MIRROR_URL`. The
example above would be fetched from `$NODE_BUILD_MIRROR_URL/v12.0.0/node-v12.0.0.tar.gz`.
It will fall back to downloading the package from the original location if:

- the package was not found on the mirror;
- the mirror is down;
- the download is corrupt, i.e. the file's checksum doesn't match;
- no tool is available to calculate the checksum; or
- `NODE_BUILD_SKIP_MIRROR` is enabled.

There is no default mirror; set `NODE_BUILD_MIRROR_URL` to use one.

If a mirror site doesn't conform to the above URL format, you can specify the
complete URL by setting `NODE_BUILD_MIRROR_PACKAGE_URL`. It behaves the same as
`NODE_BUILD_MIRROR_URL` except being a complete URL.

For more control over the construction of the mirror URL, you can specify a command
by setting `NODE_BUILD_MIRROR_CMD`. node-build will invoke `NODE_BUILD_MIRROR_CMD`
with two arguments: `package_url` and `checksum`. The provided command should
print the desired mirror's complete package URL to `STDOUT`.

#### Keeping the build directory after installation

Both `node-build` and `nodenv install` accept the `-k` or `--keep` flag, which
tells node-build to keep the downloaded source after installation. This can be
useful if you need to use `gdb` and `memprof` with Node.

Source code will be kept in a parallel directory tree `$(nodenv root)/sources`
when using `--keep` with the `nodenv install` command. You should specify the
location of the source code with the `NODE_BUILD_BUILD_PATH` environment
variable when using `--keep` with `node-build`.

#### Retry installation without v/node-/node-v prefix

The nodenv-install plugin can attempt a retry if the installation failed due
to a missing definition file. If the given node version name begins with
'v', 'node', or 'node-v', the retry will drop the prefix and try again. For
instance, if `nodenv install node-v11.0.0` fails because a definition file
does not exist by the name "node-v11.0.0", it will retry as "11.0.0".
For this retry to be attempted, the environment variable `NODENV_PREFIX_RETRY`
must be non-empty.

## Getting Help

Please see the [node-build wiki][wiki] for solutions to common problems.
Also, check out the [ruby-build wiki][].

If you can't find an answer on the wiki, open an issue on the [issue tracker][].
Be sure to include the full build log for build failures.

## Credits

Forked from [Sam Stephenson][]'s [ruby-build][] by [Will McKenzie][]
and modified for node.

[nodenv]: https://github.com/nodenv/nodenv#readme
[definitions]: https://github.com/nodenv/node-build/tree/main/share/node-build
[wiki]: https://github.com/nodenv/node-build/wiki
[build-env]: https://github.com/nodenv/node-build/wiki#suggested-build-environment
[issue tracker]: https://github.com/nodenv/node-build/issues
[node-build-update-defs]: https://github.com/nodenv/node-build-update-defs
[Sam Stephenson]: https://github.com/sstephenson
[Will McKenzie]: https://github.com/oinutter
[ruby-build]: https://github.com/rbenv/ruby-build
[ruby-build wiki]: https://github.com/rbenv/ruby-build/wiki
[node.js]: https://nodejs.org/
[io.js]: https://iojs.org/
[chakracore]: https://github.com/nodejs/node-chakracore
[graalvm]: https://www.graalvm.org/
