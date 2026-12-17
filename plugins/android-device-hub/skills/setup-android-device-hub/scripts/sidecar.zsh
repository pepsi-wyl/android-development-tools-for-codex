#!/bin/zsh -f
# Keep setup and diagnostics out of the MCP stdio stream.
setopt NO_UNSET PIPE_FAIL
component=${1:-}
case "$component" in
  device-hub) label='Android Device Hub'; required_sidecars=(device-hub) ;;
  compose-preview) label='Android Compose Preview'; required_sidecars=(compose-preview) ;;
  all) label='Android Development Tools'; required_sidecars=(device-hub compose-preview) ;;
  *) print -u2 '请选择 device-hub、compose-preview 或 all'; exit 2 ;;
esac
shift
mode=${1:-doctor}
case "$mode" in
  doctor) (( $# <= 1 )) || exit 2 ;;
  serve) [[ $# == 1 && $component != all ]] || exit 2 ;;
  setup) [[ $# == 1 || ( $# == 2 && $2 == --yes ) ]] || exit 2 ;;
  *) print -u2 '用法：sidecar.zsh <组件> doctor | setup [--yes] | serve'; exit 2 ;;
esac
components='Android CLI 及其运行时、Sidecars'
if [[ $component != compose-preview ]]; then
  components+='、Platform Tools（ADB）'
fi

report() { [[ $mode == serve ]] || print -r -u2 -- "$@"; }
fail() { print -r -u2 -- "$label · $*"; exit 1; }
missing() {
  fail "$*。请在本地会话发送「检查并设置 $label 的运行环境」，或双击项目中的 Setup.command。"
}

[[ $OSTYPE == darwin* ]] || fail "当前版本仅支持 macOS"
arch=$(/usr/bin/uname -m)
[[ $arch == arm64 || $arch == x86_64 ]] || fail "不支持的 CPU 架构 $arch"

# GUI sessions may not inherit a login shell's PATH. An explicit search path
# also allows a self-contained CLI installation, separate from Homebrew.
search=${DEVICE_HUB_CLI_PATH:-"$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"}
path=("${(@s.:.)search}" /usr/bin /bin /usr/sbin /sbin)
export PATH
cli=''
for location in "${path[@]}"; do
  # Ignore the retired SDK tools/android command.
  [[ $location == /* && $location != */tools && -f $location/android && -x $location/android ]] || continue
  cli=$location/android
  break
done

install_cli() {
  local dest="$HOME/.local/bin/android" tmp
  [[ ":${search}:" == *":${dest:h}:"* ]] || fail "请检查 DEVICE_HUB_CLI_PATH，未找到 Android CLI"
  [[ ! -e $dest && ! -L $dest ]] || fail "已有文件 $dest，未覆盖。请检查其权限"
  /bin/mkdir -p "${dest:h}" || fail "不能创建 ${dest:h}"
  tmp=$(/usr/bin/mktemp "${dest:h}/.android.XXXXXXXX") || fail "不能创建临时文件"
  local result=0
  (
    /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --retry 2 \
      --connect-timeout 15 --max-time 180 "https://dl.google.com/android/cli/latest/darwin_${arch}/android" \
      -o "$tmp" || fail "下载失败，请检查网络或访问 https://developer.android.com/tools/agents/android-cli/download"
    /bin/chmod 755 "$tmp" || fail "无法设置可执行权限"
    /usr/bin/codesign --verify --strict -R='anchor apple generic and certificate leaf[subject.OU] = "EQHXZ8M8AV"' "$tmp" \
      || fail "Google 签名检查失败，已中止安装"
    /bin/ln "$tmp" "$dest" || fail "无法安装到 $dest，未覆盖已有文件"
  ) || result=$?
  /bin/rm -f "$tmp"
  (( result == 0 )) || exit "$result"
  cli=$dest
}

android_cli() { "$cli" --no-metrics "$@"; }

check_environment() {
  local help installed
  needs=()
  needs_pack=0
  if [[ -z $cli ]]; then
    needs+=("Google Android CLI → $HOME/.local/bin/android")
    report "暂缺 Android CLI，检查范围为 $components。"
    return
  fi
  report "Android CLI · $cli"
  help=$(android_cli sidecar mcp --help </dev/null 2>&1) || fail "CLI 检查失败，检查缓存权限或版本。$help"
  local module
  for module in "${required_sidecars[@]}"; do
    [[ $help == *"$module"* ]] || fail "当前 CLI 缺少 $module 的 MCP 命令，请更新 Google Android CLI"
  done
  installed=$(android_cli packs list </dev/null) || fail "无法查询扩展包，请检查 Android CLI 版本与缓存权限"
  if [[ $'\n'$installed$'\n' != *$'\nsidecars\n'* ]]; then
    needs_pack=1
    needs+=("Google Sidecars（android packs fetch sidecars）")
  else
    report "Sidecars · 已就绪"
  fi
  if [[ $component == compose-preview ]]; then
    return 0
  fi
  sdk=$(android_cli info sdk </dev/null) || fail "无法查询 SDK，请检查 ANDROID_HOME 和 Android CLI 权限"
  [[ $sdk == /* && $sdk != *$'\n'* ]] || fail "SDK 路径无效，请检查 ANDROID_HOME"
  report "Android SDK · $sdk"
  if [[ ! -x "$sdk/platform-tools/adb" ]]; then
    needs+=("Platform Tools（ADB）→ $sdk/platform-tools")
  else
    "$sdk/platform-tools/adb" version </dev/null >/dev/null || fail "ADB 无法运行，请检查 $sdk/platform-tools/adb"
    report "ADB · $sdk/platform-tools/adb"
  fi
}

typeset -a needs
sdk=''
check_environment
if (( ${#needs} )); then
  [[ $mode == setup ]] || missing "缺少 ${(j:、:)needs}"
  report "将从 Google 下载缺少的组件 · ${(j:、:)needs}"
  report "仅补齐以下范围内缺失的依赖，无需 sudo。"
  report "$components"
  report "Android SDK 条款见 https://developer.android.com/studio/terms"
  if [[ ${2:-} != --yes ]]; then
    [[ -t 0 ]] || fail "请在终端运行 setup，或在确认安装范围后使用 setup --yes"
    read -r 'reply?继续安装吗？[y/N] ' || exit 1
    [[ $reply == [yY] || $reply == [yY][eE][sS] ]] || fail "已取消安装"
  fi
  if [[ -z $cli ]]; then
    install_cli
    android_cli --version >&2 || fail "CLI 已下载，但运行时初始化失败，请检查网络后重试"
    check_environment
  fi
  if (( needs_pack )); then
    android_cli packs fetch sidecars >&2 || fail "Sidecars 下载失败，请检查网络后重试"
  fi
  if [[ $component != compose-preview && ! -x "$sdk/platform-tools/adb" ]]; then
    android_cli sdk install platform-tools >&2 || fail "Platform Tools 安装失败，请检查 SDK 写入权限和许可提示"
  fi
  check_environment
  (( ${#needs} == 0 )) || missing "${(j:、:)needs}"
fi

if [[ $mode == serve ]]; then
  exec "$cli" --no-metrics sidecar mcp "$component"
fi
report "$label · 启动依赖已就绪。"
if [[ $component != device-hub ]]; then
  report '首次渲染需可构建的 Compose 工程、对应的 JDK 和 SDK。无需启动设备。'
fi
