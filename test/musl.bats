#!/usr/bin/env bats

load test_helper
export NODE_BUILD_CACHE_PATH=

setup() {
  stub curl "-q -fL -o * http://example.com/* : cp $FIXTURE_ROOT/\${5##*/} \$4"
}

# the platform is looked up again for each binary until one matches
stub_uname() {
  local os="$1" arch="$2"
  stub uname "-s : echo $os" \
    "-m : echo $arch" "-s : echo $os" \
    "-m : echo $arch" "-s : echo $os"
}

stub_ldd() {
  stub ldd "--version : $1" "--version : $1"
}

MUSL_LDD='{ echo "musl libc (x86_64)"; echo "Version 1.2.5"; } >&2; exit 1'
GLIBC_LDD='echo "ldd (GNU libc) 2.39"'
MISSING_LDD='echo "ldd: command not found" >&2; exit 127'

assert_installed_only() {
  assert_success
  assert_output - <<OUT
==> Downloading $1.tar.gz...
-> curl -q -fL -o $1.tar.gz http://example.com/packages/$1.tar.gz
==> Installing $1...
==> Installed $1 to ${TMP}/install
OUT
}

@test "installs the musl binary on musl" {
  stub_uname Linux x86_64
  stub_ldd "$MUSL_LDD"

  run_inline_definition <<DEF
binary linux-x64 "http://example.com/packages/glibc-1.0.0.tar.gz"
binary linux-x64-musl "http://example.com/packages/binary-1.0.0.tar.gz"
install_package "package-1.0.0" "http://example.com/packages/package-1.0.0.tar.gz" copy
DEF

  assert_installed_only binary-1.0.0
}

@test "compiles on musl if there is only a glibc binary" {
  stub_uname Linux x86_64
  stub_ldd "$MUSL_LDD"

  run_inline_definition <<DEF
binary linux-x64 "http://example.com/packages/glibc-1.0.0.tar.gz"
install_package "package-1.0.0" "http://example.com/packages/package-1.0.0.tar.gz" copy
DEF

  assert_installed_only package-1.0.0
}

@test "installs the glibc binary on glibc" {
  stub_uname Linux x86_64
  stub_ldd "$GLIBC_LDD"

  run_inline_definition <<DEF
binary linux-x64-musl "http://example.com/packages/musl-1.0.0.tar.gz"
binary linux-x64 "http://example.com/packages/binary-1.0.0.tar.gz"
install_package "package-1.0.0" "http://example.com/packages/package-1.0.0.tar.gz" copy
DEF

  assert_installed_only binary-1.0.0
}

@test "assumes glibc, without printing an error, if ldd is missing" {
  stub_uname Linux x86_64
  stub_ldd "$MISSING_LDD"

  run_inline_definition <<DEF
binary linux-x64-musl "http://example.com/packages/musl-1.0.0.tar.gz"
binary linux-x64 "http://example.com/packages/binary-1.0.0.tar.gz"
install_package "package-1.0.0" "http://example.com/packages/package-1.0.0.tar.gz" copy
DEF

  assert_installed_only binary-1.0.0
}

@test "only checks for musl on linux" {
  stub_uname Darwin x86_64
  stub_ldd "$MUSL_LDD"

  run_inline_definition <<DEF
binary darwin-x64 "http://example.com/packages/binary-1.0.0.tar.gz"
install_package "package-1.0.0" "http://example.com/packages/package-1.0.0.tar.gz" copy
DEF

  assert_installed_only binary-1.0.0
}
