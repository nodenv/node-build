#!/usr/bin/env bats

load test_helper
export MAKE=make
export MAKE_OPTS='-j 2'
export -n CFLAGS CXXFLAGS NODE_CFLAGS NODE_CXXFLAGS
export -n CC
export -n NODE_CONFIGURE_OPTS

@test "CC=clang by default on OS X 10.10" {
  mkdir -p "$INSTALL_ROOT"
  cd "$INSTALL_ROOT"

  stub_repeated uname '-s : echo Darwin'
  stub sw_vers '-productVersion : echo 10.10'
  # shellcheck disable=SC2016
  stub make \
    'echo "make $(inspect_args "$@")" >> build.log' \
    'echo "make $(inspect_args "$@")" >> build.log'

  cat > ./configure <<CON
#!${BASH}
echo ./configure "\$@" > build.log
echo CC=\$CC >> build.log
echo CFLAGS=\${CFLAGS-no} >> build.log
CON
  chmod +x ./configure

  run_inline_definition <<DEF
build_package_standard node
DEF

  assert_success
  run cat build.log
  assert_output - <<OUT
./configure --prefix=$INSTALL_ROOT
CC=clang
CFLAGS=no
make -j 2
make install
OUT

  unstub uname
  unstub sw_vers
  unstub make
}

# Stubs ./configure and make to log the compiler flags each one sees
stub_flag_logging_build() {
  mkdir -p "$INSTALL_ROOT"
  cd "$INSTALL_ROOT" || return 1

  stub_repeated uname '-s : echo Linux'
  local log_make='echo "make $(inspect_args "$@") CFLAGS=${CFLAGS-unset} CXXFLAGS=${CXXFLAGS-unset}" >> build.log'
  stub make "$log_make" "$log_make"

  cat > ./configure <<CON
#!${BASH}
echo "./configure CFLAGS=\${CFLAGS-unset} CXXFLAGS=\${CXXFLAGS-unset}" > build.log
CON
  chmod +x ./configure
}

@test "NODE_CFLAGS and NODE_CXXFLAGS reach configure, make and make install" {
  stub_flag_logging_build

  NODE_CFLAGS=-O2 NODE_CXXFLAGS=-O1 run_inline_definition <<DEF
build_package_standard node
DEF

  assert_success
  run cat build.log
  assert_output - <<OUT
./configure CFLAGS=-O2 CXXFLAGS=-O1
make -j 2 CFLAGS=-O2 CXXFLAGS=-O1
make install CFLAGS=-O2 CXXFLAGS=-O1
OUT

  unstub uname
  unstub make
}

@test "NODE_CFLAGS and NODE_CXXFLAGS are appended to CFLAGS and CXXFLAGS" {
  stub_flag_logging_build

  CFLAGS=-g CXXFLAGS=-g NODE_CFLAGS=-O2 NODE_CXXFLAGS=-O1 run_inline_definition <<DEF
build_package_standard node
DEF

  assert_success
  run cat build.log
  assert_output - <<OUT
./configure CFLAGS=-g -O2 CXXFLAGS=-g -O1
make -j 2 CFLAGS=-g -O2 CXXFLAGS=-g -O1
make install CFLAGS=-g -O2 CXXFLAGS=-g -O1
OUT

  unstub uname
  unstub make
}

@test "CFLAGS and CXXFLAGS are left unset by default" {
  stub_flag_logging_build

  run_inline_definition <<DEF
build_package_standard node
DEF

  assert_success
  run cat build.log
  assert_output - <<OUT
./configure CFLAGS=unset CXXFLAGS=unset
make -j 2 CFLAGS=unset CXXFLAGS=unset
make install CFLAGS=unset CXXFLAGS=unset
OUT

  unstub uname
  unstub make
}

@test "package compiler flags don't carry over to the next package" {
  stub_flag_logging_build
  stub uname '-s : echo Linux'
  local log_make='echo "make $(inspect_args "$@") CFLAGS=${CFLAGS-unset} CXXFLAGS=${CXXFLAGS-unset}" >> build.log'
  stub make "$log_make" "$log_make"

  NODE_CFLAGS=-O2 NODE_CXXFLAGS=-O1 run_inline_definition <<DEF
build_package_standard node
mv build.log node.log
build_package_standard other
DEF

  assert_success
  run cat build.log
  assert_output - <<OUT
./configure CFLAGS=unset CXXFLAGS=unset
make -j 2 CFLAGS=unset CXXFLAGS=unset
make install CFLAGS=unset CXXFLAGS=unset
OUT

  unstub uname
  unstub make
}
