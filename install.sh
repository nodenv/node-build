#!/bin/sh
# Usage: PREFIX=/usr/local ./install.sh
#
# Installs node-build under $PREFIX.

set -e

cd "$(dirname "$0")"

if [ -z "${PREFIX}" ]; then
  PREFIX="/usr/local"
fi

BIN_PATH="${PREFIX}/bin"
SHARE_PATH="${PREFIX}/share/node-build"
MAN_PATH="${PREFIX}/share/man/man1"
HOOK_PATH="${PREFIX}/etc/nodenv.d"

mkdir -p "$BIN_PATH" "$SHARE_PATH" "$MAN_PATH" "$HOOK_PATH"

install -p bin/* "$BIN_PATH"
install -p -m 0644 share/node-build/* "$SHARE_PATH"
install -p -m 0644 share/man/man1/*.1 "$MAN_PATH"
cp -Rp etc/nodenv.d/* "$HOOK_PATH"
