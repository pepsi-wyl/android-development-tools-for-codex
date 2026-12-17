# 常见问题

[返回首页](../README.md) · [安装教程](INSTALL.md) · [旧版迁移](MIGRATION.md)

| 现象 | 先检查什么 | 处理方法 |
| --- | --- | --- |
| 添加市场失败 | Source 是否指向仓库根目录，是否能读取仓库 | 检查网络和工作区策略。私有仓库需要相应访问权限。不要填 ZIP 链接 |
| 只显示一个插件 | 是否选中了正确的插件市场，是否设置了 Sparse paths | 清空稀疏路径限制，确认仓库根目录下有 `.agents/plugins/marketplace.json` 和两个插件目录 |
| 标签缺失或提示 `unknown MCP server` | 会话是否早于安装时间 | 先按 ⌘N 新建本地会话，再打开右侧「＋」。仍无效时检查安装状态和依赖 |
| 找不到专用「设置」按钮 | 相关技能是否已启用 | 在本地会话发送[设置指令](INSTALL.md#github)。已有源码时也可运行 `./Setup.command --all --check` |
| 检查 CLI 时提示权限或缓存锁错误 | Android CLI 是否能访问自己的缓存目录 | 核对权限提示，在普通终端中运行相同检查。不要把锁错误当成缺少软件 |
| CLI 找不到子命令 | `android sidecar mcp --help` 是否列出所选工具 | 更新 [Google Android CLI](https://developer.android.com/tools/agents/android-cli/download)。检查 PATH 中是否误用了旧版 SDK 的 `tools/android` |

## 设备列表为空

通过 `android info sdk` 确认当前 SDK，再检查该 SDK 的 `platform-tools/adb`。如果 ADB 已在 PATH 中，可直接运行 `adb devices -l`。设备状态为 `unauthorized` 时，需要在设备上核对并允许调试。没有物理设备时，可启动已有 AVD。插件不会自动创建 AVD 或安装系统镜像。

启动独立的 `android device hub` 与准备插件依赖是两个流程。插件使用 `android packs fetch sidecars` 获取资源包，并通过 `android sidecar mcp device-hub` 启动。

## Compose Preview 没有内容

首次打开时可能还没有渲染结果。先在包含 Gradle 工程的本地会话里请求渲染。若项目有多个模块，请指明目标模块和变体。

在可信工程的根目录运行 `android preview list :app@debug` 可以检查预览函数是否能被发现。这会构建目标模块。若命令失败，请按构建日志检查 Gradle、JDK、编译 SDK、Compose tooling 和依赖仓库。只装预览不需要模拟器。

## 同名市场冲突

使用 `codex plugin marketplace list` 确认 `android-development-tools` 指向的目录或 Git 地址。切换本地源与 Git 源时，先记下所选插件和旧源位置，再移除不再使用的源、添加新源并重新选装。不要删除仍在使用的本地源码目录。
