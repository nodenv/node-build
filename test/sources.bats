#!/usr/bin/env bats

load test_helper

setup() {
  unset GITHUB_ACTIONS
  mkdir -p "$TMP"
  cd "$BATS_TEST_DIRNAME/.."
}

definition() {
  echo "$1" > "$TMP/definition"
}

@test "shipped definitions use only trusted sources" {
  run script/check-sources
  assert_success
  refute_output
}

@test "trusted sources pass" {
  cat > "$TMP/definition" <<'DEF'
binary linux-x64 "https://nodejs.org/dist/v4.0.0/node-v4.0.0-linux-x64.tar.gz#abc"
install_git "node-dev" "${NODE_BUILD_GIT_URL:-https://github.com/nodejs/node.git}" main standard
downloads="https://nodejs.org/download/nightly"
DEF
  run script/check-sources "$TMP/definition"
  assert_success
  refute_output
}

@test "untrusted host fails" {
  definition 'install_package "node-v4.0.0" "https://example.com/node-v4.0.0.tar.gz#abc"'
  run script/check-sources "$TMP/definition"
  assert_failure
  assert_output "$TMP/definition:1: untrusted source: https://example.com/node-v4.0.0.tar.gz"
}

@test "lookalike hosts fail" {
  cat > "$TMP/definition" <<'DEF'
install_package "a" "https://nodejs.org.example.com/a.tar.gz"
install_package "b" "https://nodejs.org@example.com/b.tar.gz"
install_package "c" "https://evilnodejs.org/c.tar.gz"
DEF
  run script/check-sources "$TMP/definition"
  assert_failure
  assert_line --index 0 --partial ":1: untrusted source: https://nodejs.org.example.com/"
  assert_line --index 1 --partial ":2: untrusted source: https://nodejs.org@example.com/"
  assert_line --index 2 --partial ":3: untrusted source: https://evilnodejs.org/"
}

@test "GitHub owner not on the list fails" {
  definition 'install_git "node-dev" "https://github.com/nodejsfork/node.git" main standard'
  run script/check-sources "$TMP/definition"
  assert_failure
  assert_output --partial "untrusted source: https://github.com/nodejsfork/node.git"
}

@test "non-https URL from a trusted host fails" {
  definition 'install_package "node-v4.0.0" "http://nodejs.org/dist/v4.0.0/node-v4.0.0.tar.gz"'
  run script/check-sources "$TMP/definition"
  assert_failure
  assert_output --partial "untrusted source: http://nodejs.org/dist/"
}

@test "annotates untrusted sources under GitHub Actions" {
  definition 'install_package "node-v4.0.0" "https://example.com/node.tar.gz"'
  GITHUB_ACTIONS=true run script/check-sources "$TMP/definition"
  assert_failure
  assert_line --index 0 "::warning file=$TMP/definition,line=1,title=Untrusted source::https://example.com/node.tar.gz"
}
