#!/usr/bin/env bats

load test_helper

HOOK="${BATS_TEST_DIRNAME}/../etc/nodenv.d/doctor/definitions.bash"
DEFAULT_DEFS="${BATS_TEST_DIRNAME}/../share/node-build"
DEFAULT_COUNT="$(find "$DEFAULT_DEFS/" -mindepth 1 -maxdepth 1 -type f | wc -l | tr -d ' ')"

setup() {
  export NODENV_ROOT="${TMP}/nodenv"
  mkdir -p "$NODENV_ROOT"
  unset NODE_BUILD_DEFINITIONS NODE_BUILD_ROOT
}

# Sources the doctor hook the way nodenv-doctor does
run_hook() {
  run bash -c 'source "$1"' -- "$HOOK"
}

@test "lists node-build's own definitions" {
  run_hook

  assert_success
  assert_output "$DEFAULT_DEFS ($DEFAULT_COUNT definitions)"
}

@test "lists definition directories in search order" {
  mkdir -p "$TMP/custom" "$NODENV_ROOT/plugins/node-build-foo/share/node-build"
  touch "$TMP/custom/22-custom" "$TMP/custom/23-custom"
  touch "$NODENV_ROOT/plugins/node-build-foo/share/node-build/foo-1.0.0"
  export NODE_BUILD_DEFINITIONS="$TMP/custom"

  run_hook

  assert_success
  assert_output - <<OUT
$TMP/custom (2 definitions)
$NODENV_ROOT/plugins/node-build-foo/share/node-build (1 definitions)
$DEFAULT_DEFS ($DEFAULT_COUNT definitions)
OUT
}

@test "uses NODE_BUILD_ROOT in place of node-build's own definitions" {
  mkdir -p "$TMP/root/share/node-build"
  export NODE_BUILD_ROOT="$TMP/root"

  run_hook

  assert_success
  assert_output "$TMP/root/share/node-build (0 definitions)"
}

@test "fails for a directory that doesn't exist" {
  export NODE_BUILD_DEFINITIONS="$TMP/missing"

  run_hook

  assert_failure
  assert_output - <<OUT
$TMP/missing (not found)
$DEFAULT_DEFS ($DEFAULT_COUNT definitions)
OUT
}
