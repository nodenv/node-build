#!/usr/bin/env bats

load test_helper
export NODE_BUILD_SKIP_MIRROR=1
export NODE_BUILD_CACHE_PATH=

setup() {
  export NODE_BUILD_BUILD_PATH="${TMP}/source"
  mkdir -p "${NODE_BUILD_BUILD_PATH}"
}

@test "failed download displays error message" {
  stub curl false

  install_fixture definitions/without-checksum
  assert_failure
  assert_output --partial "error: failed to download package-1.0.0.tar.gz"
}

@test "no download tool" {
  skip "This test fails on ubuntu-20 for some reason"
  export -n NODE_BUILD_HTTP_CLIENT
  clean_path="$(remove_commands_from_path curl wget aria2c)"

  PATH="$clean_path" install_fixture definitions/without-checksum
  assert_failure
  # shellcheck disable=SC2016
  assert_output --partial 'error: install `curl`, `wget`, or `aria2c` to download packages'
}

@test "using aria2c if available" {
  export NODE_BUILD_ARIA2_OPTS=
  export -n NODE_BUILD_HTTP_CLIENT
  stub aria2c "--allow-overwrite=true --no-conf=true --console-log-level=warn --stderr -o * http://example.com/* : cp $FIXTURE_ROOT/\${7##*/} \$6"

  install_fixture definitions/without-checksum
  assert_success
  assert_output --partial "Downloading package-1.0.0.tar.gz..."
  unstub aria2c
}

@test "fetching from git repository" {
  stub git "clone --depth 1 --single-branch --branch main http://example.com/packages/package.git package-dev : mkdir package-dev"

  run_inline_definition <<DEF
install_git "package-dev" "http://example.com/packages/package.git" main copy
DEF
  assert_success
  assert_output --partial "Cloning http://example.com/packages/package.git..."
  unstub git
}

@test "fetching from git repository at specific ref" {
  stub git \
    "clone --single-branch --branch my-branch http://example.com/packages/package.git package-dev : mkdir package-dev" \
    "-C package-dev checkout -q deadbeef : true"

  run_inline_definition <<DEF
install_git "package-dev" "http://example.com/packages/package.git" my-branch@deadbeef copy
DEF
  assert_success
  assert_output --partial "Cloning http://example.com/packages/package.git..."
  unstub git
}

@test "updating existing git repository" {
  mkdir -p "${NODE_BUILD_BUILD_PATH}/package-dev"
  stub git \
    "-C package-dev fetch --depth 1 origin +main : true" \
    "-C package-dev checkout -q -B main origin/main : true"

  run_inline_definition <<DEF
install_git "package-dev" "http://example.com/packages/package.git" main copy
DEF
  assert_success
  assert_output --partial "Cloning http://example.com/packages/package.git..."
  unstub git
}

@test "updating existing git repository at specific ref" {
  mkdir -p "${NODE_BUILD_BUILD_PATH}/package-dev"
  stub git \
    "-C package-dev fetch origin +my-branch@deadbeef : true" \
    "-C package-dev checkout -q deadbeef : true"

  run_inline_definition <<DEF
install_git "package-dev" "http://example.com/packages/package.git" my-branch@deadbeef copy
DEF
  assert_success
  assert_output --partial "Cloning http://example.com/packages/package.git..."
  unstub git
}

@test "zip package is deprecated" {
  stub curl "-q -fL -o * http://example.com/* : cp $FIXTURE_ROOT/package-1.0.0.tar.gz \$4"
  stub unzip "-oq * : tar xzf \$2"

  install_fixture definitions/with-zip-package
  assert_success
  assert_output --partial "WARNING: .zip packages are deprecated"
  assert [ -x "${INSTALL_ROOT}/bin/package" ]

  unstub curl
  unstub unzip
}

@test "tar.gz package is not deprecated" {
  stub curl "-q -fL -o * http://example.com/* : cp $FIXTURE_ROOT/\${5##*/} \$4"

  install_fixture definitions/without-checksum
  assert_success
  refute_output --partial "deprecated"

  unstub curl
}
