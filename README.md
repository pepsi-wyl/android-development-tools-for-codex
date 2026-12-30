# Android Development Tools for Codex

在 Codex 的会话旁操作 Android 设备，或并排查看同一个 Compose 组件的浅色与深色预览。两个插件可独立安装，也可以在同一会话里一起用。

**Windows x64 测试版 · macOS · 本地会话**　[安装教程](docs/INSTALL.md) · [从旧版迁移](docs/MIGRATION.md) · [故障排查](docs/TROUBLESHOOTING.md)

> **Windows 用户请选测试分支** `feature/windows-x64`。本分支的两个插件都需要 Codex 能从 PATH 找到 Node.js 22 或更高版本，不需要安装 npm 库。[稳定版 v1.0.0](https://github.com/pepsi-wyl/android-development-tools-for-codex/releases/tag/v1.0.0) 仅支持 macOS。

<table>
  <tr>
    <th width="50%">Android Device Hub</th>
    <th width="50%">Android Compose Preview</th>
  </tr>
  <tr>
    <td><a href="plugins/android-device-hub/assets/device-hub.png"><img src="plugins/android-device-hub/assets/device-hub.png" alt="Pixel 10 Pro 模拟器的实时桌面，左侧有电源、音量、旋转和导航按钮" width="100%"></a></td>
    <td><a href="plugins/android-compose-preview/assets/compose-preview.png"><img src="plugins/android-compose-preview/assets/compose-preview.png" alt="同一张每周里程卡片的浅色与深色 Compose 预览" width="100%"></a></td>
  </tr>
  <tr>
    <td>选择真机或模拟器，直接点击、滑动，检查应用的实际运行效果。</td>
    <td>渲染 <code>@Preview</code>，保存代码后重新渲染。无需连接设备。</td>
  </tr>
</table>

两张截图均来自 Google 原版 MCP 面板，分别展示 Pixel 10 Pro 模拟器和示例组件。点击图片可查看原图。

## 在 Codex 中安装

1. 在 Codex 桌面端打开 **插件 → 添加 → 添加插件市场**。
2. 在 **Source** 中填入 `pepsi-wyl/android-development-tools-for-codex`，在 **Git ref** 中填入 `feature/windows-x64`，留空 **Sparse paths**。
3. 选择 **Android Development Tools for Codex**，分别点击想用的插件旁的 **安装**。
4. 在本地会话中发送对应的设置指令，确认缺少的组件及下载位置。准备好后，按 **Ctrl+N**（Mac 上按 **⌘N**）新建本地会话，在右侧 **＋** 中打开插件。

| 想使用的功能 | 首次设置时发送 | 开始使用 |
| --- | --- | --- |
| 设备投屏 | 检查并设置 Android Device Hub | 选择在线设备旁的 **Start mirroring** |
| 界面预览 | 检查并设置 Android Compose Preview | 在可信的 Android 项目中发送「渲染当前模块的 Compose 预览」 |

**已有测试分支源码？** 保留完整目录，Windows 双击 [Setup.cmd](Setup.cmd)，macOS 双击 [Setup.command](Setup.command)。输入 `1` 只装投屏，`2` 只装预览，`3` 全装。再次运行可加装其他组件，不会卸载已选插件。更多选项见[本地安装与命令行](docs/INSTALL.md#local)。

**偏好终端？** 执行第一行添加市场，再选择需要的插件安装。若已通过桌面端添加市场，可跳过第一行。

```sh
codex plugin marketplace add pepsi-wyl/android-development-tools-for-codex --ref feature/windows-x64
codex plugin add android-device-hub@android-development-tools
codex plugin add android-compose-preview@android-development-tools
```

## 可以这样用

**验证一次改动**　打开 Android Device Hub，选定模拟器，再请 Codex「把当前应用的 debug 版运行到这台模拟器，检查登录页在键盘弹出后是否还能看到提交按钮」。

**比较两种主题**　在项目中为组件准备浅色和深色两个 `@Preview`，请 Codex「渲染这两个预览」。修改并保存代码后，再发送「重新渲染上一次的预览」。只打开标签时，面板显示当前会话上次的结果，首次使用可能为空。

## 环境和兼容性

- 需要能安装本地插件的 Codex 桌面端。插件使用 Google Android CLI，无需安装 Antigravity，也不修改客户端程序。
- 两个插件共用 Sidecars。Device Hub 还需要 ADB。单装 Compose Preview 不要求 ADB 或模拟器，实际渲染需要可构建的 Android 工程及匹配的 JDK 和 SDK。
- 本分支面向原生 Windows x64 和 macOS。Windows 请使用本地 Windows 会话，不使用 WSL。ARM Windows 和 Intel Mac 尚未验证。
- [Windows 自动化测试](https://github.com/pepsi-wyl/android-development-tools-for-codex/actions/workflows/windows-x64.yml?query=branch%3Afeature%2Fwindows-x64) 检查安装、MCP 数据和 Compose 渲染。仍需在 Windows 桌面验证右侧菜单、实际投屏与触控。

市场 ID 为 `android-development-tools`。本项目是社区维护的本地集成，界面和设备服务由 Google Android CLI 提供。

[更新与卸载](docs/INSTALL.md#maintenance) · [开发与验证](docs/DEVELOPMENT.md) · [Google Android CLI](https://developer.android.com/tools/agents/android-cli/download) · [OpenAI 插件文档](https://developers.openai.com/plugins/build/plugins)
