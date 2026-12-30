---
name: setup-android-compose-preview
description: 在 macOS 或原生 Windows x64 上设置 Android Compose Preview，排查预览空白或在 Codex 里用 Google MCP 渲染、重渲染 Jetpack Compose 的 @Preview。
---

## 初始设置

以本技能目录为基准，检查 `node --version`（建议 22 或更高版本），运行 `node "<本技能目录>/scripts/sidecar.cjs" compose-preview doctor`。Windows 请使用原生 PowerShell。若 CLI 缓存锁被沙箱阻止，说明原因并用所需权限重试。缺少依赖时说明下载项和位置，仅在用户要求安装或补齐依赖后执行 `node "<本技能目录>/scripts/sidecar.cjs" compose-preview setup --yes`。签名验证失败时停止安装。只设置预览时不安装 Device Hub、ADB 或模拟器。

确认已就绪后调用 `preview_state`。旧会话找不到新工具时，建议新建本地会话（Windows 按 Ctrl+N，Mac 按 ⌘N）。

## 显示预览

- 查看上次结果用 `preview_state`。初次打开可能没有结果，需要先渲染。修改并保存同一项目的代码后，可调用 `preview_rerender`。
- 渲染新目标用 `preview_render`，传入实际工程的绝对路径 `project_dir`、模块和变体 `reference`（如 `gradle://.?:app@debug`）和 `fqns` 数组。可在工程目录用 `android preview list :app@debug --format=json` 发现预览函数全名。以用户项目为准，不要将插件安装目录当作工程根目录。
- 构建只针对用户指定的可信工程。缺少 JDK、编译平台或 Compose tooling 时报告构建错误和具体缺失项。检查返回的渲染状态与图片，不要将空列表视为渲染成功。
