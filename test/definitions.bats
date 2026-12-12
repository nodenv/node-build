#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031

load test_helper
# shellcheck disable=SC2012
NUM_DEFINITIONS="$(ls "$BATS_TEST_DIRNAME"/../share/node-build | wc -l)"

@test "list all local definitions" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "$NODE_BUILD_DEFINITIONS"
  touch "${NODE_BUILD_DEFINITIONS}/23.0.0-alpha.1"
  touch "${NODE_BUILD_DEFINITIONS}/24.0.0-rc.1"

  run node-build --definitions
  assert_success
  assert_output --partial "0.10.40"
  assert_output --partial "iojs-3.3.1"
  assert_output --partial "22.x-dev"
  assert_output --partial "22.x-next"
  assert_output --partial "chakracore-nightly"
  assert_output --partial "23.0.0-alpha.1"
  assert_output --partial "24.0.0-rc.1"
  assert [ "${#lines[*]}" -eq "$((NUM_DEFINITIONS + 2))" ]
}

@test "custom NODE_BUILD_ROOT: nonexistent" {
  export NODE_BUILD_ROOT="$TMP"
  refute [ -e "${NODE_BUILD_ROOT}/share/node-build" ]
  run node-build --definitions
  assert_success
  refute_output
}

@test "custom NODE_BUILD_ROOT: single definition" {
  export NODE_BUILD_ROOT="$TMP"
  mkdir -p "${NODE_BUILD_ROOT}/share/node-build"
  touch "${NODE_BUILD_ROOT}/share/node-build/4.2.1-test"
  run node-build --definitions
  assert_success
  assert_output "4.2.1-test"
}

@test "one path via NODE_BUILD_DEFINITIONS" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "$NODE_BUILD_DEFINITIONS"
  touch "${NODE_BUILD_DEFINITIONS}/4.2.1-test"
  run node-build --definitions
  assert_success
  assert_output --partial "4.2.1-test"
  assert [ "${#lines[*]}" -eq "$((NUM_DEFINITIONS + 1))" ]
}

@test "multiple paths via NODE_BUILD_DEFINITIONS" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions:${TMP}/other"
  mkdir -p "${TMP}/definitions"
  touch "${TMP}/definitions/4.2.1-test"
  mkdir -p "${TMP}/other"
  touch "${TMP}/other/4.0.0-test"
  run node-build --definitions
  assert_success
  assert_output --partial "4.2.1-test"
  assert_output --partial "4.0.0-test"
  assert [ "${#lines[*]}" -eq "$((NUM_DEFINITIONS + 2))" ]
}

@test "installing definition from NODE_BUILD_DEFINITIONS by priority" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions:${TMP}/other"
  mkdir -p "${TMP}/definitions"
  echo true > "${TMP}/definitions/4.2.1-test"
  mkdir -p "${TMP}/other"
  echo false > "${TMP}/other/4.2.1-test"
  run bin/node-build "4.2.1-test" "${TMP}/install"
  assert_success
  refute_output
}

@test "installing definition by prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  echo false > "${TMP}/definitions/1.8.6"
  echo false > "${TMP}/definitions/1.9.3"
  echo true  > "${TMP}/definitions/1.9.10"
  echo false > "${TMP}/definitions/1.90.0"
  echo false > "${TMP}/definitions/2.0.0"

  run bin/node-build "1.9" "${TMP}/install"
  assert_success
  refute_output
}

@test "resolve failure" {
  run bin/node-build --resolve "doesntexist"
  assert_failure
  refute_output
}

@test "resolve definition by version prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/1.8.6"
  touch "${TMP}/definitions/1.9.3"
  touch "${TMP}/definitions/1.9.10"
  touch "${TMP}/definitions/1.90.0"
  touch "${TMP}/definitions/2.0.0"

  run bin/node-build --resolve "1.9"
  assert_success
  assert_output "1.9.10"
}

@test "resolve definition by exact match" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/3.2.1"

  run bin/node-build --resolve "3.2.1"
  assert_success
  assert_output "3.2.1"
}

@test "resolve definition by exact match and node prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/3.2.1"

  run bin/node-build --resolve "node-3.2.1"
  assert_success
  assert_output "3.2.1"
}

@test "resolve definition with node prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/1.8.6"
  touch "${TMP}/definitions/1.9.3"
  touch "${TMP}/definitions/1.9.10"
  touch "${TMP}/definitions/1.90.0"
  touch "${TMP}/definitions/2.0.0"

  run bin/node-build --resolve "node-1.9"
  assert_success
  assert_output "1.9.10"
}

@test "resolve definition by exact match and v prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/3.2.1"

  run bin/node-build --resolve "v3.2.1"
  assert_success
  assert_output "3.2.1"

  run bin/node-build --resolve "node-v3.2.1"
  assert_success
  assert_output "3.2.1"
}

@test "resolve definition with v prefix" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/1.9.3"
  touch "${TMP}/definitions/1.9.10"
  touch "${TMP}/definitions/2.0.0"

  run bin/node-build --resolve "v1.9"
  assert_success
  assert_output "1.9.10"

  run bin/node-build --resolve "node-v1.9"
  assert_success
  assert_output "1.9.10"
}

@test "resolve definition starting with v by exact match" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/v8-canary"
  touch "${TMP}/definitions/8.0.0"

  run bin/node-build --resolve "v8-canary"
  assert_success
  assert_output "v8-canary"
}

@test "resolve definition named with node prefix by exact match" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/node-dev"
  touch "${TMP}/definitions/22.0.0"

  run bin/node-build --resolve "node-dev"
  assert_success
  assert_output "node-dev"
}

@test "resolve definition by implementation name" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/foonode-1.8.6"
  touch "${TMP}/definitions/foonode-1.9.3"
  touch "${TMP}/definitions/1.9.10"
  touch "${TMP}/definitions/1.90.0"
  touch "${TMP}/definitions/2.0.0"

  run bin/node-build --resolve "FooNode"
  assert_success
  assert_output "foonode-1.9.3"
}

@test "resolve definition by implementation name and version" {
  export NODE_BUILD_DEFINITIONS="${TMP}/definitions"
  mkdir -p "${TMP}/definitions"

  touch "${TMP}/definitions/foo-1.8.6"
  touch "${TMP}/definitions/foo-1.9.3"
  touch "${TMP}/definitions/1.9.10"
  touch "${TMP}/definitions/1.90.0"
  touch "${TMP}/definitions/2.0.0"

  run bin/node-build --resolve "foo-1.8"
  assert_success
  assert_output "foo-1.8.6"
}

@test "installing nonexistent definition" {
  run node-build "nonexistent" "${TMP}/install"
  assert [ "$status" -eq 2 ]
  assert_output "node-build: definition not found: nonexistent"
}

@test "sorting Node versions" {
  export NODE_BUILD_ROOT="$TMP"
  mkdir -p "${NODE_BUILD_ROOT}/share/node-build"
  expected="0.8.9
0.10.40
4.0.0
4.2.3
4.11.1
10.0.0
iojs-0.12.0-dev
iojs-1.0.0
iojs-1.x-dev
iojs-3.3.1"
  for ver in $expected; do
    touch "${NODE_BUILD_ROOT}/share/node-build/$ver"
  done
  run node-build --definitions
  assert_success
  assert_output "$expected"
}

@test "filtering previous Node versions" {
  export NODE_BUILD_ROOT="$TMP"
  mkdir -p "${NODE_BUILD_ROOT}/share/node-build"

  eol_versions="17.0.0
17.9.1
19.0.0
19.9.0
21.0.0
21.7.3
graal+ce_java11-19.3.0
graal+ce_java11-19.3.0.2
graal+ce_java8-19.3.0
graal+ce_java8-19.3.0.2
graal+ce_java11-19.3.1
graal+ce_java8-19.3.1
iojs-1.0.0
iojs-1.8.4
iojs-2.0.0
iojs-2.5.0
iojs-3.0.0
iojs-3.3.1"

pre_versions="9.x-dev
22.x-next
22.2.0-alpha.1
22.2.0-rc.1
23.0.0-alpha.1
23.0.0-alpha.2
chakracore-nightly
graal+ce-1.0.0-rc1"

  all_versions="$eol_versions
$pre_versions
18.0.0
18.20.2
20.0.0
20.12.2
22.0.0
22.1.0
chakracore-8.1.2
chakracore-8.11.1
chakracore-10.0.0
chakracore-10.13.0
graal+ce-19.0.0
graal+ce-19.2.1
graal+ce_java11-19.3.0
graal+ce_java11-19.3.0.2
graal+ce_java8-19.3.0
graal+ce_java8-19.3.0.2
graal+ce_java11-19.3.1
graal+ce_java8-19.3.1
graal+ce_java11-20.0.0
graal+ce_java8-20.0.0"

  expected="18.20.2
20.12.2
22.1.0
chakracore-8.11.1
chakracore-10.13.0
graal+ce-19.2.1
graal+ce_java11-20.0.0
graal+ce_java8-20.0.0"

  for ver in $all_versions; do
    touch "${NODE_BUILD_ROOT}/share/node-build/$ver"
  done

  for eol in $eol_versions; do
    echo "warn_eol" >> "${NODE_BUILD_ROOT}/share/node-build/$eol"
  done

  run node-build --list
  assert_success
  assert_output "$expected"
}

@test "removing duplicate Node versions" {
  export NODE_BUILD_ROOT="$TMP"
  export NODE_BUILD_DEFINITIONS="${NODE_BUILD_ROOT}/share/node-build"
  mkdir -p "$NODE_BUILD_DEFINITIONS"
  touch "${NODE_BUILD_DEFINITIONS}/0.10.3"
  touch "${NODE_BUILD_DEFINITIONS}/4.2.0"

  run node-build --definitions
  assert_success
  assert_output - <<OUT
0.10.3
4.2.0
OUT
}
