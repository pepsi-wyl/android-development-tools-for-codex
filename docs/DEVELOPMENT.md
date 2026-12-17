# 开发与验证

[返回首页](../README.md) · [安装教程](INSTALL.md)

市场清单位于 [`.agents/plugins/marketplace.json`](../.agents/plugins/marketplace.json)。两个插件的安装策略均为 `AVAILABLE`，允许用户独立选装。

| 插件 | Google Android CLI 入口 | 会话入口工具 |
| --- | --- | --- |
| [Android Device Hub](../plugins/android-device-hub/.mcp.json) | `android sidecar mcp device-hub` | `device_hub_show` |
| [Android Compose Preview](../plugins/android-compose-preview/.mcp.json) | `android sidecar mcp compose-preview` | `preview_state` |

插件分别缓存，所以各自携带同一份 `scripts/sidecar.zsh`。修改共享脚本后同步两份，递增相关插件版本，并测试安装器。`doctor` 检测启动环境，`setup` 准备依赖，`serve` 检查后将进程交给 Google CLI。安装进度应与 MCP 标准输出分离。

## 离线验证

在仓库根目录执行。测试通过临时的 CLI 替身检查单装、全装、重复选择、取消、共享依赖和标准输入输出。不会使用开发者的 SDK。

```sh
/bin/zsh -f tests/environment.zsh
```

## 实际 MCP 验证

需要已配置的 Google CLI。下面的脚本使用 Python 3.9+ 标准库，Python 只用于测试。`--plugin` 可以指定另一份已安装的插件目录。

```sh
python3 tests/mcp_smoke.py --component device-hub
python3 tests/mcp_smoke.py --component compose-preview
```

如需检验视频帧，将示例序列号换成自己的模拟器。测试不会保存画面。

```sh
python3 tests/mcp_smoke.py --component device-hub --emulator emulator-5554
```

如需生成预览图片，填入可信工程的绝对路径、模块和函数全名。

```sh
python3 tests/mcp_smoke.py --component compose-preview \
  --project-dir /path/to/project --reference 'gradle://.?:app@debug' \
  --fqn com.example.ui.HomeScreenKt.HomeScreenPreview
```

测试通过时，输出中应包含已完成的预览函数和 PNG 路径。可打开[示例渲染结果](compose-preview.png)查看单个组件的输出格式。

## 目录与截图

- 市场清单、每个插件的 `.codex-plugin/plugin.json` 与 `.mcp.json` 都要随仓库保留。检查 Git 忽略规则是否意外排除了隐藏文件。
- README 和插件详情复用两个插件各自 `assets/` 下的 PNG。截图来自本地测试环境加载的 Google MCP 原版界面，示例使用 Pixel 10 Pro 模拟器和两种配色的 Compose 卡片。
- 新截图应避免包含设备序列号、私人项目名、凭据或用户内容。重新打包后从解压目录执行离线测试。
