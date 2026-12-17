# 安装 Android Development Tools for Codex

[返回首页](../README.md) · [旧版迁移](MIGRATION.md) · [故障排查](TROUBLESHOOTING.md)

同一台 Mac 选择一种安装方式即可。通过 GitHub 获取更新，选[方式一](#github)。已有源码、ZIP 或希望在终端选择组件，选[方式二](#local)。如果装过 `device-hub-local`，先看[旧版迁移](MIGRATION.md)。

## 安装前

- 在支持本地插件的 Codex 桌面端使用本地会话。工作区管理员可能限制自定义插件源。
- 安装或更新时需要访问相应的下载源。安装器优先复用现有工具。未安装 Google Android CLI 时会下载适配 Mac 架构的启动器、验证签名，安装到 `~/.local/bin/android`。不会使用 `sudo`，不会覆盖已有启动器或修改 shell 配置。
- 请核对[下载来源](https://developer.android.com/tools/agents/android-cli/download)与 [Android SDK 条款](https://developer.android.com/studio/terms)。只对可信项目执行构建，只操作自己有权使用的设备。

<a id="github"></a>
## 方式一 · 在 Codex 里从 GitHub 选装

### 第一步　添加市场

在仓库首页点击 **Code → HTTPS**，复制整个仓库的地址。打开 Codex 侧栏的 **插件**，点右上角 **添加 → 添加插件市场**（Add a marketplace）。界面文字可能因版本或语言略有不同。

| 输入框 | 填写内容 |
| --- | --- |
| Source | `pepsi-wyl/android-development-tools-for-codex`，也可粘贴本仓库的 HTTPS 地址 |
| Git ref | 留空以跟随默认分支，或填写 `v1.0.0` 固定到首个正式版 |
| Sparse paths | 留空，确保同时获取市场清单、插件、技能和图片 |

点击 **添加市场**。不要将单个插件子目录、`marketplace.json` 文件或 ZIP 下载链接填进 Source。市场名用于添加后的查找，不能代替仓库地址。

### 第二步　选择组件

在插件来源列表切换到 **Android Development Tools for Codex**。找到 **Android Device Hub** 或 **Android Compose Preview**，分别点击 **安装**。两者都要时，逐个安装即可。

如果客户端没有添加市场的按钮，可在终端使用下列命令。第一行只需执行一次，后两行按需选择。

```sh
codex plugin marketplace add pepsi-wyl/android-development-tools-for-codex
codex plugin add android-device-hub@android-development-tools
codex plugin add android-compose-preview@android-development-tools
```

### 第三步　准备依赖

在新的本地会话里选中所装插件，发送相应指令。若有「设置」按钮，也可以直接从那里开始。

| 插件 | 发送给 Codex 的指令 | 检查范围 |
| --- | --- | --- |
| Android Device Hub | 检查并设置 Android Device Hub | Android CLI、Sidecars、SDK 路径和 ADB |
| Android Compose Preview | 检查并设置 Android Compose Preview | Android CLI 和 Sidecars |

引导会先检查，再提示缺失项。两个插件复用 Google 提供的同一份 Sidecars 资源包。只装预览不会要求安装 ADB。只装投屏不会为了预览而下载渲染引擎。依赖准备好后跳到[首次验证](#verify)。

<a id="local"></a>
## 方式二 · 从源码目录或 ZIP 安装

打开 [v1.0.0 发布页](https://github.com/pepsi-wyl/android-development-tools-for-codex/releases/tag/v1.0.0)，选择 `Android-Development-Tools-for-Codex-1.0.0.zip`。如需校验，同时下载 `SHA256SUMS.txt` 到同一目录，在该目录执行 `shasum -a 256 -c SHA256SUMS.txt`，确认输出为 `OK`。

1. 解压后把项目放在打算长期保留的位置。目录中应同时有 `Setup.command`、`plugins/` 和隐藏的 `.agents/`。Codex 将把这个目录登记为本地源。
2. 双击 `Setup.command`。如果终端无法找到 Codex，请在能够运行 `codex --version` 的终端里进入项目根目录，执行 `/bin/zsh -f ./Setup.command`。
3. 选择组件，核对插件名、路径与下载范围。输入 `y` 并回车继续。确认提示处直接回车会取消。

```text
Android Development Tools for Codex

  1   Android Device Hub       设备投屏与控制
  2   Android Compose Preview  渲染 @Preview
  3   安装全部
  0   退出

请选择 1、2 或 3，也可输入 1,2：[0]
```

偏好命令行时，在项目根目录任选一行。`--check` 只检查启动依赖，不安装插件或构建项目。确认过下载范围后，可以用 `--yes` 跳过安装询问。

```sh
./Setup.command device-hub
./Setup.command compose-preview
./Setup.command --all
./Setup.command --all --check
```

成功后保留项目目录。以后再选其中一个，只会安装或更新该组件。已经通过 GitHub 添加同一市场的用户，请直接在插件目录里加装，避免另行登记同名本地源。

<a id="verify"></a>
## 首次验证

按 **⌘N** 新建本地会话，打开右侧 **＋**。只安装一个组件时，只需验证对应的标签。

### Android Device Hub

1. 启动已有的 Android 模拟器，或连接已开启 USB 调试并完成授权的设备。
2. 点击 **Android Device Hub**，确认列表中出现目标设备。在设备行选择 **Start mirroring**。
3. 看到实时桌面后，可尝试点击应用图标、滑动列表，再点击左侧 **Home**。**Back to devices** 返回设备列表，**Stop** 会停止模拟器。

[查看 Pixel 10 Pro 投屏截图](../plugins/android-device-hub/assets/device-hub.png)

### Android Compose Preview

1. 在 Codex 打开包含 `@Preview` 的 Android 工程根目录，确认模块、Gradle 变体、JDK 和编译平台可用。
2. 在本地会话中发送「请列出 app 模块 debug 变体中的 Compose 预览，渲染其中一个」。如果模块名称或变体不同，请据实替换。
3. 打开 **Android Compose Preview**，确认出现组件图像。修改组件并保存后，发送「重新渲染上一次的预览」。只打开标签不会自动构建项目。

首次渲染可能下载 Google 的 Gradle 支持包、预览引擎和工程依赖。测试时预览引擎下载约 280 MB，实际大小取决于版本。

[查看浅色和深色预览截图](../plugins/android-compose-preview/assets/compose-preview.png)

<a id="maintenance"></a>
## 更新与卸载

**查看安装状态**　确认已选插件的 `installed` 和 `enabled` 均为 `true`。

```sh
codex plugin list --marketplace android-development-tools --json
```

**更新 GitHub 源**　先刷新市场，再按需重新安装目标插件。如果使用本地源，请先更新本地目录，再运行 `Setup.command`。

```sh
codex plugin marketplace upgrade android-development-tools
```

**卸载**　从下面两行中选择要移除的插件，不必同时卸载。

```sh
codex plugin remove android-device-hub@android-development-tools
codex plugin remove android-compose-preview@android-development-tools
```

确认两个插件都不再使用后，可选地移除插件源。Google Android CLI、SDK、模拟器和工程文件会保留。

```sh
codex plugin marketplace remove android-development-tools
```

参考 [OpenAI 插件市场文档](https://developers.openai.com/plugins/build/plugins) 和 [Google Compose 预览文档](https://developer.android.com/tools/agents/android-cli/commands/preview_render)。
