#!/bin/zsh -f
# Exercise both standalone packages without touching real Codex or Android installations.
set -eu
root=${0:A:h:h}
hub="$root/plugins/android-device-hub/skills/setup-android-device-hub/scripts/sidecar.zsh"
preview="$root/plugins/android-compose-preview/skills/setup-android-compose-preview/scripts/sidecar.zsh"
cmp "$hub" "$preview"
cmp "${hub:r}.cjs" "${preview:r}.cjs"
node_bin=$(whence -p node)
sandbox=$(/usr/bin/mktemp -d)
trap '/bin/rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home with spaces"
export DEVICE_HUB_CLI_PATH="$HOME/.local/bin"
export ANDROID_HOME="$HOME/Android SDK"
export PATH="$DEVICE_HUB_CLI_PATH:/usr/bin:/bin"
mkdir -p "$DEVICE_HUB_CLI_PATH"
ln -s "$node_bin" "$DEVICE_HUB_CLI_PATH/node"
cd "$sandbox"

run_sidecar() {
  local script=$hub
  [[ $1 != compose-preview ]] || script=$preview
  node "${script:r}.cjs" "$@" >out 2>err
}
expect_missing() {
  if run_sidecar "$1" serve; then print -u2 'Unexpected success'; exit 1; fi
  [[ ! -s out ]]
  grep -qF "$2" err
}
check_installs() {
  local expected=$1
  shift
  : > installs
  "$root/Setup.command" "$@" --yes >out 2>err || { cat err; exit 1; }
  [[ $(<installs) == "$expected" ]]
}

expect_missing device-hub 'Google Android CLI'
expect_missing compose-preview 'Google Android CLI'
if run_sidecar device-hub setup </dev/null; then exit 1; fi
[[ ! -e "$DEVICE_HUB_CLI_PATH/android" ]]

cat >"$DEVICE_HUB_CLI_PATH/android" <<'CLI'
#!/bin/zsh -f
set -eu
[[ $1 == --no-metrics ]]
shift
case "$*" in
  'sidecar mcp --help') print 'device-hub, compose-preview' ;;
  'info sdk') print sdk >> sdk-checks; print -r -- "$ANDROID_HOME" ;;
  'packs list') [[ ! -f ready ]] || print sidecars ;;
  'packs fetch sidecars') print pack >> downloads; touch ready; print 'pack installed' ;;
  'sdk install platform-tools')
    print adb >> downloads
    mkdir -p "$ANDROID_HOME/platform-tools"
    ln -s /usr/bin/true "$ANDROID_HOME/platform-tools/adb"
    print 'adb installed' ;;
  'sidecar mcp device-hub'|'sidecar mcp compose-preview') print "$3" >selected; /bin/cat ;;
  *) exit 9 ;;
esac
CLI
cat >"$DEVICE_HUB_CLI_PATH/codex" <<'CLI'
#!/bin/zsh -f
case "$1 $2" in
  'plugin marketplace') [[ $3 == add && -f "$4/.agents/plugins/marketplace.json" ]] ;;
  'plugin add') print -r -- "$3" >> installs ;;
  *) exit 9 ;;
esac
CLI
chmod +x "$DEVICE_HUB_CLI_PATH"/{android,codex}
expect_missing compose-preview 'Sidecars'
[[ ! -e sdk-checks ]]
if "$root/Setup.command" invalid --yes >out 2>err; then exit 1; fi
if "$root/Setup.command" --all </dev/null >out 2>err; then exit 1; fi
[[ ! -e downloads && ! -e installs ]]

pre_id='android-compose-preview@android-development-tools'
hub_id='android-device-hub@android-development-tools'
check_installs "$pre_id" compose-preview
[[ $(<downloads) == pack && ! -e sdk-checks && ! -e "$ANDROID_HOME" ]]
"$root/Setup.command" compose-preview --check >out 2>err
expect_missing device-hub 'Platform Tools'
check_installs "$hub_id" device-hub
check_installs "$hub_id"$'\n'"$pre_id" --all
check_installs "$hub_id"$'\n'"$pre_id" compose-preview device-hub device-hub
"$root/Setup.command" --all --check >out 2>err
[[ $(<downloads) == $'pack\nadb' ]]
print -r -- '{"jsonrpc":"2.0","id":1}' >input
for component in device-hub compose-preview; do
  run_sidecar "$component" serve <input
  cmp input out
  [[ ! -s err && $(<selected) == "$component" ]]
done
print 'PASS · 预览单装无 ADB、投屏单装、全装、重复选择、拒绝安装、共享依赖和两个 MCP 入口'
