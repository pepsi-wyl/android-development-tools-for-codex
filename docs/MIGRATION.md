# 从旧市场迁移到 1.0.0

[返回首页](../README.md) · [安装教程](INSTALL.md)

首次安装请直接阅读[安装教程](INSTALL.md)。已使用 `android-development-tools` 的 0.4.0 用户只需[更新现有插件](INSTALL.md#maintenance)。以下步骤适用于仍使用 `device-hub-local` 的用户。两个插件名保持不变，变化的是 `@` 后面的市场 ID。

| 组件 | 旧标识 | 新标识 |
| --- | --- | --- |
| 设备投屏 | `android-device-hub@device-hub-local` | `android-device-hub@android-development-tools` |
| Compose 预览 | `android-compose-preview@device-hub-local` | `android-compose-preview@android-development-tools` |

## 迁移步骤

1. 在插件目录确认原先启用了哪些组件。安装新市场后只选择这些组件。使用旧版本地目录时，可先执行 `codex plugin list --marketplace device-hub-local --json` 记录选择。
2. 按[安装教程](INSTALL.md)添加新市场，或在新版项目目录运行 `Setup.command`。可继续使用已有 Android CLI、SDK 和 Sidecars。
3. 运行下方检查命令，确认新 ID 对应的目标插件已安装并启用。新建本地会话，检查右侧标签。新源无法使用时先保留旧安装。
4. 验证通过后再清理旧 ID。仅移除自己原来装过的插件，最后移除旧源。若旧记录已不存在，跳过相应命令。

```sh
codex plugin list --marketplace android-development-tools --json
```

### 仅用于清理旧记录

```sh
codex plugin remove android-device-hub@device-hub-local
codex plugin remove android-compose-preview@device-hub-local
codex plugin marketplace remove device-hub-local
```

如果团队在项目配置、安装脚本或文档中引用了旧的完整插件标识，也需要按上表更新。旧版 ZIP 中的安装器仍使用原来的 ID，不要用它更新新版插件。
