# Lists the directories nodenv-install searches for build definitions,
# the same way nodenv-install and node-build look them up.

NODE_BUILD_INSTALL_PREFIX="${BASH_SOURCE%/etc/nodenv.d/doctor/*}"

shopt -s nullglob
for plugin_path in "$NODENV_ROOT"/plugins/*/share/node-build; do
  NODE_BUILD_DEFINITIONS="${NODE_BUILD_DEFINITIONS}:${plugin_path}"
done

# shellcheck disable=SC2206
IFS=: NODE_BUILD_DEFINITIONS=($NODE_BUILD_DEFINITIONS ${NODE_BUILD_ROOT:-$NODE_BUILD_INSTALL_PREFIX}/share/node-build)

status=0
for DEFINITION_DIR in "${NODE_BUILD_DEFINITIONS[@]}"; do
  if [ -d "$DEFINITION_DIR" ]; then
    echo "$DEFINITION_DIR ($(find "$DEFINITION_DIR/" -type f | grep -c ^) definitions)"
  elif [ -n "$DEFINITION_DIR" ]; then
    echo "$DEFINITION_DIR (not found)"
    status=1
  fi
done
return "$status"
