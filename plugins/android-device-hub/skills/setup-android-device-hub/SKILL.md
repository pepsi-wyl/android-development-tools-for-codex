---
name: setup-android-device-hub
description: 在 macOS 或原生 Windows x64 上设置 Android Device Hub、检查 Android CLI、Sidecars 和 ADB，或排查安装后会话缺少设备面板的问题。正常打开已配置的投屏时直接调用 device_hub_show。
---

以当前 SKILL.md 所在目录为基准，用绝对路径执行下列命令。不要依赖聊天的工作目录，也不要改 Codex 客户端或手工编辑其配置。

1. 检查 `node --version`（建议 22 或更高版本），然后运行 `node "<本技能目录>/scripts/sidecar.cjs" device-hub doctor`。Windows 请使用原生 PowerShell。若沙箱挡住了 Android CLI 的缓存锁，申请带有说明的命令权限后重试。不要把访问失败当作缺少软件。
2. 已就绪就跳过安装。缺少依赖时，说明缺失项、下载来源和位置。用户只要求检查时，报告结果即可。用户要求安装或补齐依赖时，运行 `node "<本技能目录>/scripts/sidecar.cjs" device-hub setup --yes`。需要用户确认的许可或选择留给用户处理。签名验证失败时停止安装，不要跳过检查。
3. 安装后再次运行 doctor。工具可用时调用 `device_hub_show`，默认不传设备，核实设备列表。空列表表示暂时没有在线设备，不能据此判断安装失败。仅需真机时无需安装模拟器、系统镜像或 Android Studio。
4. 若当前会话找不到工具、出现 `unknown MCP server` 或更新后仍使用旧入口，提示用户新建本地会话（Windows 按 Ctrl+N，Mac 按 ⌘N），在右侧「＋」打开 Android Device Hub。区分环境检查结果和桌面端实测结果。
