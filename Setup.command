#!/bin/zsh -f
setopt NO_UNSET PIPE_FAIL
root=${0:A:h}
marketplace=android-development-tools
interactive=0
yes=0
check=0
hub=0
preview=0
typeset -a choices packages

usage() {
  print '用法：./Setup.command [device-hub] [compose-preview] [--all] [--check] [--yes]'
  print '不带参数时通过菜单选择。--check 仅检查依赖，--yes 跳过安装确认。'
}
die() { print -u2 -- "$*"; exit 1; }
if (( $# == 0 )); then
  [[ -t 0 ]] || { usage; exit 2; }
  interactive=1
  print 'Android Development Tools for Codex'
  print
  print '  1   Android Device Hub       设备投屏与控制'
  print '  2   Android Compose Preview  渲染 @Preview'
  print '  3   安装全部'
  print '  0   退出'
  print
  read -r 'selection?请选择 1、2 或 3，也可输入 1,2：[0] ' || exit 1
  [[ -n $selection && $selection != 0 ]] || exit 0
  selection=${selection//,/ }
  choices=(${=selection})
else
  choices=("$@")
fi

for choice in "${choices[@]}"; do
  case "$choice" in
    1|device-hub) hub=1 ;;
    2|compose-preview) preview=1 ;;
    3|--all|all) hub=1; preview=1 ;;
    --check) (( ! interactive )) || exit 2; check=1 ;;
    --yes) (( ! interactive )) || exit 2; yes=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; exit 2 ;;
  esac
done
(( hub || preview )) || { usage; exit 2; }
if (( hub )); then packages+=(android-device-hub); fi
if (( preview )); then packages+=(android-compose-preview); fi
component=${packages[1]#android-}
if (( hub && preview )); then component=all; fi
launcher="$root/plugins/$packages[1]/skills/setup-$packages[1]/scripts/sidecar.cjs"
[[ -r $launcher ]] || die '找不到引导脚本，请保留完整项目目录。'
node_bin=$(whence -p node) || node_bin=''
if [[ ! -x $node_bin ]]; then
  for candidate in /opt/homebrew/bin/node /usr/local/bin/node /Applications/ChatGPT.app/Contents/Resources/node; do
    if [[ -x $candidate ]]; then node_bin=$candidate; break; fi
  done
fi
[[ -x $node_bin ]] || die '需要 Node.js 22 或更新版本。请确保 Codex 可以从 PATH 找到 node。'
if (( check )); then exec "$node_bin" "$launcher" "$component" doctor; fi

# Prefer the CLI from the current shell. Finder may not have a Node/NVM PATH.
client=$(whence -p codex) || client=''
if [[ ! -x $client ]]; then
  for candidate in /Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex \
                   "$HOME/.local/bin/codex" /opt/homebrew/bin/codex /usr/local/bin/codex; do
    if [[ -x $candidate ]]; then client=$candidate; break; fi
  done
fi
[[ -x $client ]] || die '找不到 Codex CLI。请先安装 Codex，或在能运行 codex 的终端中启动此脚本。'
print -r -- "即将安装或更新：${(j:、:)packages}。未选中的插件保持原状。"
print -r -- "本地插件源：$root"
print '将复用已有 Android CLI 和 Sidecars，缺少时从 Google 下载。'
if (( hub )); then print 'Device Hub 还会检查并按需安装 Platform Tools（ADB）。'; fi
if (( preview )); then print 'Compose Preview 在首次渲染时可能额外下载预览引擎和构建依赖。'; fi
print 'Android SDK 条款见 https://developer.android.com/studio/terms'
if (( ! yes )); then
  [[ -t 0 ]] || die '在终端确认安装，或在确认以上范围后传入 --yes。'
  read -r 'answer?继续安装吗？[y/N] ' || exit 1
  [[ $answer == [yY] || $answer == [yY][eE][sS] ]] || { print '已取消。'; exit 0; }
fi

"$node_bin" "$launcher" "$component" setup --yes || die '环境准备失败，尚未注册插件。'
"$client" plugin marketplace add "$root" || die '添加本地插件源失败，请核对 Codex 版本及同名插件源路径。'
for name in "${packages[@]}"; do
  "$client" plugin add "$name@$marketplace" || die "安装 $name 失败。已完成的组件会保留，可重新选择失败的组件安装。"
  print -r -- "✓ $name"
done
print '安装完成。按 ⌘N 新建本地会话，点击右侧「＋」选择已安装的工具。'
if (( preview )); then print '首次预览请在 Android 项目中发送「渲染当前模块的 Compose 预览」。'; fi
if (( interactive )); then read -r 'answer?按回车键关闭此窗口…'; fi
