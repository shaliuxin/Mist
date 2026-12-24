<!-- markdownlint-disable-next-line first-line-heading no-inline-html  -->
<img align="left" width="128" height="128" src="README%20Resources/App%20Icon.png" alt="App Icon">

# MIST - macOS Installer Super Tool

![Latest Release](https://img.shields.io/github/v/release/ninxsoft/Mist?display_name=tag&label=Latest%20Release&sort=semver) ![Downloads](https://img.shields.io/github/downloads/ninxsoft/Mist/total?label=Downloads) [![Linting](https://github.com/ninxsoft/Mist/actions/workflows/linting.yml/badge.svg)](https://github.com/ninxsoft/Mist/actions/workflows/linting.yml) [![Unit Tests](https://github.com/ninxsoft/Mist/actions/workflows/unit_tests.yml/badge.svg)](https://github.com/ninxsoft/Mist/actions/workflows/unit_tests.yml) [![Build](https://github.com/ninxsoft/Mist/actions/workflows/build.yml/badge.svg)](https://github.com/ninxsoft/Mist/actions/workflows/build.yml)

> **Fork 修改说明（shaliuxin）**：本 fork 基于上游 `e2067cc`，在 `main` 与 `fix/issues-2026` 分支包含针对 macOS 27.3 / Golden Gate 的适配修复、英文与简体中文多语言界面及按系统语言自动选择，并发布了 ad-hoc 签名构建 [Mist 0.42-adhoc](https://github.com/shaliuxin/Mist/releases/tag/v0.42-adhoc)。具体改动、验证范围与安装注意事项见下方 [Fork 修改说明](#fork-修改说明shaliuxin)。

A Mac utility that automatically downloads macOS Firmwares / Installers:

![Example Screenshot](README%20Resources/Example.png)

<!-- markdownlint-disable no-trailing-punctuation -->

## :information_source: Check out [mist-cli](https://github.com/ninxsoft/mist-cli) for the companion command-line tool!

## ![Slack](README%20Resources/Slack.png) Check out [#mist](https://macadmins.slack.com/archives/CF0CFM5B7) on the [Mac Admins Slack](https://macadmins.slack.com) to discuss all things Mist!

<!-- markdownlint-enable no-trailing-punctuation -->
<!-- markdownlint-disable no-inline-html -->

<a href="https://www.buymeacoffee.com/ninxsoft"><img width="214" height="60" src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee"></a>

<!-- markdownlint-enable no-inline-html -->

## Features

- [x] List all available macOS Firmwares / Installers available for download:
  - Display names, versions, builds, release dates and sizes
  - Optionally show beta versions of macOS
  - Filter macOS versions that are compatible with the Mac the app is being run from
  - Export lists as **CSV**, **JSON**, **Property List** or **YAML**
- [x] Download available macOS Firmwares / Installers:
  - For Apple Silicon Macs:
    - Download a Firmware Restore file (.ipsw)
    - Validates the SHA-1 checksum upon download
    - Copy firmware URLs to clipboard
  - For Intel based Macs (Universal for macOS Big Sur and later):
    - Generate an Application Bundle (.app)
    - Generate a Disk Image (.dmg)
    - Generate a Bootable Disk Image (.iso)
      - For use with virtualization software (ie. Parallels Desktop, UTM, VMware Fusion, VirtualBox)
    - Generate a macOS Installer Package (.pkg)
      - Supports packages on **macOS Big Sur and newer** with a massive 12GB+ payload!
    - Optionally codesign Disk Images and macOS Installer Packages
    - Cache downloads to speed up build operations
    - Select custom Software Update Catalogs, allowing you to list and download macOS Installers from the following:
      - **Standard:** The default catalog that ships with macOS
      - **Customer Seed:** The catalog available as part of the [AppleSeed Program](https://appleseed.apple.com/)
      - **Developer Seed:** The catalog available as part of the [Apple Developer Program](https://developer.apple.com/programs/)
      - **Public Seed:** The catalog available as part of the [Apple Beta Software Program](https://beta.apple.com/)
      - **Note:** Catalogs from the Seed Programs may contain beta / unreleased versions of macOS. Ensure you are a member of these programs before proceeding.
    - Validates the Chunklist checksums upon download
  - Automatic retries for failed downloads!

**Note:** Depending on what **Mist** downloads, you may require allowing **Full Disk Access** for **Mist** via [System Settings](https://support.apple.com/en-us/guide/mac-help/mh15217/13.0/mac/13.0):

![Full Disk Access](README%20Resources/Full%20Disk%20Access.png)

## Build Requirements

- Swift **6.3.1** | Xcode **26.0**.
- Runs on macOS Monterey **12.0** and later.

## Download

- Grab the latest version of **Mist** from the [releases page](https://github.com/ninxsoft/Mist/releases).
- Alternatively, install via [Homebrew](https://brew.sh) by running `brew install --cask mist`

## Fork 修改说明（shaliuxin）

本节记录本 fork 相对上游 `ninxsoft/Mist`（基线 `e2067cc`）的全部改动。所有改动位于 `main` 与 `fix/issues-2026` 分支，最终提交为 `1ede59d`，共涉及 84 个文件（新增 1955 行、删除 404 行）。

### 主要修复

- **Golden Gate 安装器命名与路径（#241 / #245）**：`Installer.applicationName` 对 27.x 返回 `Install macOS 27 Golden Gate`（beta 追加 ` beta`）；`temporaryInstallerURL` 增加运行时动态发现；`TaskManager` 将安装器 URL 求值移入任务闭包。
- **社区补丁整合**：合并 PR #229（Apple Silicon 上旧版安装器 ISO/USB 支持与 ad-hoc 签名）、PR #232（macOS 15.6+ 主机创建 10.13–10.15 安装器）、PR #235（下载进度上限钳制为 100%）；针对 #246 增加 `launchctl print-disabled` 诊断与启用提示。
- **启动崩溃修复**：移除 `ContentView`、`ListRowFirmware`、`ListRowInstaller`、`FooterView`、`LogView`、`SettingsInstallersCacheView` 中 `@State` 的 `NSOpenPanel/NSSavePanel` 默认值，改为按需创建，修复 macOS 27.3 上的 `AttributeGraph precondition_failure`。
- **本地 ad-hoc 签名适配**：`Mist/Info.plist` 与 `MistHelperTool/Info.plist` 的签名要求放宽为仅校验 identifier，版本号升至 `0.42`，并构建后显式 ad-hoc 签名 helper 与 app。
- **安装器包合并（macOS 27 App Management）**：`InstallerCreator.mergeInstalledApplication` 先在 `.mist-staging-<UUID>` 暂存目录中组装合并副本，再把受保护的原始 `.app` 重命名后删除，避免 `kTCCServiceSystemPolicyAppBundles` 对包内写入的拦截；合并 `ditto` 由 app 进程执行。
- **目标目录替换（SMB 网络卷）**：`DirectoryRemover.remove` 优先在当前登录用户进程中删除，`.app` 先改名为 `.mist-remove-<UUID>` 再删，失败时才回退到特权 helper，解决 root helper 在 SMB 共享卷上无权删除的问题。
- **ISO 转换前强制 detach**：`Installer.temporaryISOMountPointURL` 改为使用安装器最终卷名；`DiskImageUnmounter.unmountImage(at:)` 解析 `hdiutil info -plist` 按映像设备强制 detach，修复 `createinstallmedia` 改名导致卸载跳过、进而 `hdiutil convert failed - 资源暂时不可用` 的问题。
- **多语言与简体中文界面**：新增 `LocalizationManager` 与 `en.lproj` / `zh-Hans.lproj` 各 303 个键的本地化资源，界面、日志、错误与通知文本统一走 `L10n.string`；支持“跟随系统 / English / 简体中文”三模式，依据 `Locale.preferredLanguages` 与 `AppleLanguages` 自动选择，并响应系统语言变化即时刷新。
- **本地化格式化崩溃修复**：`L10n.string` 改为安全替换 `%@` 占位符，不再通过 Foundation 的 Objective-C 格式解释器传递数值参数；同时将 `Double/UInt64.bytesString()`、`MistError.invalidFileSize` 与 `MistError.invalidTerminationStatus` 的数值显式转为字符串，修复进度视图显示小于 1000 字节时触发的 `EXC_BAD_ACCESS (SIGSEGV)`。

### 构建与验证

- 验证命令：`xcodebuild -scheme Mist -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath /tmp/mist_build CODE_SIGNING_ALLOWED=NO -disableAutomaticPackageResolution OTHER_SWIFT_FLAGS='-disable-sandbox' build`，结果为 `BUILD SUCCEEDED`；`MistTests` 为 `TEST SUCCEEDED`。
- 新增 `Scripts/verify_installer_naming.sh`，对 27.0、27.0 beta、26.0、15.8、10.15、10.13 的命名与动态发现做断言，输出 `ALL CHECKS PASSED`。
- 新增 `MistTests.testSystemLanguageDetection`、`testLocalizationBundles` 与 `testLocalizedNumericArguments`；独立 Swift harness 直接编译项目真实源码，验证 `%@` 传入 `Int`、`UInt64`、`Int32` 数值时不再崩溃。
- 产物通过 `codesign --verify --deep --strict`；发行 DMG 通过 `hdiutil verify`，挂载后再次验证应用签名。
- 已逐项验证 TCC 环境下的文件操作与 `hdiutil convert`，尚未在图形界面中完整重跑 18 GB 端到端导出流程。

### 发行产物与安装

- Release：[v0.42-adhoc](https://github.com/shaliuxin/Mist/releases/tag/v0.42-adhoc)，附件 `Mist-0.42-arm64.dmg`（15,795,748 字节，SHA256 `d13300bc4d23535495852194b9b1bc4789e9d911f3dc43fc6a244fa8883869e2`）。
- 打开 DMG 后将 `Mist.app` 拖到 `Applications`。
- 本构建为 **ad-hoc 签名**，不含 Apple Developer ID 签名。首次运行或重新构建后，请在「系统设置 → 隐私与安全性 → 完全磁盘访问权限」中重新开关 Mist，并允许系统弹出的网络卷访问提示。
- 放宽签名要求与 `0.42` 版本号仅用于本地开发；若向原项目提交上游 PR，需要恢复 Developer ID 签名要求。

### 参考来源（MLA）

- ninxsoft. "Issue #241." *GitHub*, github.com/ninxsoft/Mist/issues/241.
- ninxsoft. "Issue #245." *GitHub*, github.com/ninxsoft/Mist/issues/245.
- ninxsoft. "Issue #246." *GitHub*, github.com/ninxsoft/Mist/issues/246.
- ninxsoft. "Pull Request #229." *GitHub*, github.com/ninxsoft/Mist/pull/229.
- ninxsoft. "Pull Request #232." *GitHub*, github.com/ninxsoft/Mist/pull/232.
- ninxsoft. "Pull Request #235." *GitHub*, github.com/ninxsoft/Mist/pull/235.
- ninxsoft. "Mist." *GitHub*, github.com/ninxsoft/Mist.
- 用户. "Mist 0.42 崩溃报告（Incident Identifier 788C7BEF-2B3F-4BE7-BEEF-6ED2153A790E）." 本地崩溃报告, 24 Dec. 2026.

## Credits / Thank You

- Project created and maintained by Nindi Gill ([ninxsoft](https://github.com/ninxsoft)).
- JP Simard ([jpsim](https://github.com/jpsim)) for [Yams](https://github.com/jpsim/Yams), used to export lists as YAML.
- Josh Kaplan ([jakaplan](https://github.com/jakaplan)) for [Blessed](https://github.com/trilemma-dev/Blessed) and [SecureXPC](https://github.com/trilemma-dev/SecureXPC), which are used to support the Privileged Helper Tool.
- The Sparkle Project ([sparkle-project](https://github.com/sparkle-project)) for [Sparkle](https://github.com/sparkle-project/Sparkle), used to auto update Mist.
- Callum Jones ([cj123](https://github.com/cj123)) for [IPSW Downloads API](https://ipswdownloads.docs.apiary.io), used to determine macOS Firmware metadata.

## License

> Copyright © 2021-2026 Nindi Gill
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.
