# ClawTank

**用 RDP 连入你的 Mac。开源、硬件加速、无需云服务。**

[English](README.md) · **简体中文**

[![CI](https://github.com/HMAKT99/ClawTank/actions/workflows/ci.yml/badge.svg)](https://github.com/HMAKT99/ClawTank/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/HMAKT99/ClawTank?include_prereleases&label=release)](https://github.com/HMAKT99/ClawTank/releases)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![HMAKT99/ClawTank MCP server](https://glama.ai/mcp/servers/HMAKT99/ClawTank/badges/score.svg)](https://glama.ai/mcp/servers/HMAKT99/ClawTank)
![Platform: macOS 14+ on Apple silicon](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20silicon-lightgrey)

[安装](#安装) · [连接](#连接) · [常见问题](#常见问题) · [故障排查](#故障排查) · [文档](docs/README.md) · [帮助测试 Beta 版](#帮助测试-beta-版)

ClawTank 是一个面向 macOS 的原生 RDP 服务端。用任何标准远程桌面客户端连上你的 Mac，即可获得流畅的完整桌面：Windows 上的 Windows App、Mac、iPad 和 iPhone 上的 Windows App、Android 上的 Microsoft RDP 应用、Windows 自带的 `mstsc`，或 Linux 上的 FreeRDP。

**家里有一台 Mac mini 或 Mac Studio？** 可以用你的 MacBook、Windows PC、iPad 或 Linux 访问它。桌面会以 Retina 清晰度适配你的窗口，无需欺骗用的 HDMI 假显示器，也不经过任何云。

<p align="center">
  <img src="docs/media/hero.png" width="100%" alt="一台 MacBook、Windows PC、iPad 或 iPhone、Linux PC 通过 RDP（TLS + NLA、H.264、音频、剪贴板）连接运行 ClawTank 的 Mac mini 或 Mac Studio">
</p>

<p align="center">
  <img src="docs/media/settings.png" width="49%" alt="ClawTank 设置窗口的通用标签页：登录时启动、保持唤醒、交换 Ctrl 与 Command、统计浮层、声音和剪贴板选项">
  <img src="docs/media/connect-guide.png" width="49%" alt="ClawTank 内置连接向导，展示从 Mac 使用 Windows App 连接的步骤">
</p>

> **状态：0.9 Beta。** 下文每个功能都由每次提交上的自动化测试、实机测量和 FreeRDP 互通测试覆盖。与 Microsoft 客户端（Windows App、`mstsc`）、无头 Mac mini 和真实网络的实测正在进行中：请[帮助测试](#帮助测试-beta-版)或[报告问题](https://github.com/HMAKT99/ClawTank/issues)。

## 功能

- **快：** H.264 视频由 Mac 的媒体引擎编码，经 RDP 图形管线发送。在 Apple silicon 上约 60 fps，CPU 占用低于 10%。
- **适配你的屏幕：** 桌面会实时调整到客户端窗口大小。Retina 虚拟显示器让文字清晰，无头 Mac 也无需 HDMI 假显示器。
- **接近本地体验：**
  - 键盘和鼠标，包括滚轮、中键和后退/前进键
  - 光标形状在客户端绘制
  - 系统音频、双向剪贴板（文本、富文本、图片）
  - 文件和文件夹的复制粘贴
- **默认安全：**
  - TLS 加网络级身份验证（NLA），并使用独立密码（绝不使用你的 macOS 密码）
  - 仅限局域网、失败登录锁定、审计日志
- **随处可达：** 配合 Tailscale，无需端口转发，也不向公网暴露任何东西（[指南](docs/remote-access.md)）。
- **Agent API 与 MCP 服务端：** 让 Mac 上的 AI Agent 截屏并操纵 Mac，支持按 Agent 发放令牌、审计日志和可见的停止按钮（[指南](docs/agent-api.md)）。
- **自由且开源：** Apache-2.0 许可，公司亦可使用。无账号、无遥测、无云。

## 与其他方案对比

| | **ClawTank** | macOS 屏幕共享 | Chrome Remote Desktop |
|---|---|---|---|
| 协议 | RDP | 基于 VNC（Apple 扩展） | 专有协议，经 Google 中转 |
| 从 Windows 用自带工具连接 | ✅ `mstsc` / Windows App | ❌ 需要 VNC 客户端 | ❌ 需要 Chrome |
| iPad / iPhone / Android | ✅ Windows App / Microsoft RDP 应用 | 第三方 VNC 应用 | ✅ Chrome Remote Desktop 应用 |
| 需要账号 | 否 | 否 | Google 账号 |
| 流量路径 | 直连（局域网或你自己的 Tailscale） | 直连 | 经 Google 服务器建立连接；直连失败时由 Google 中转 |
| 硬件视频编码 | ✅ H.264 | 高性能模式（Mac 到 Mac、Apple silicon） | — |
| 桌面随客户端窗口调整大小 | ✅ | — | — |
| 无假显示器的无头 Mac | ✅ 虚拟显示器 | — | — |
| 价格 / 许可 | 免费，Apache-2.0 | macOS 自带 | 免费，闭源 |

基于各产品的公开文档。欢迎指正。“—”表示我们未作验证。

## 安装

**要求：** macOS 14 Sonoma 或更高版本，Apple silicon。Intel Mac：从源码构建（未测试）。

1. 从 [Releases](https://github.com/HMAKT99/ClawTank/releases) 下载 `ClawTank-<version>-arm64.dmg`。可选择用 `SHA256SUMS` 校验：
   ```sh
   shasum -a 256 ~/Downloads/ClawTank-*.dmg
   ```
2. 打开 DMG，把 **ClawTank** 拖入 **应用程序**。
3. **首次启动（此 Beta 尚未公证）：**
   1. 打开 ClawTank。macOS 提示无法验证开发者。
   2. 点 **完成**，然后进入 **系统设置 → 隐私与安全性**。
   3. 向下滚动到关于 ClawTank 的提示，点 **仍要打开**，再用密码或触控 ID 确认。

   只需做一次。若偏好终端：`xattr -dr com.apple.quarantine /Applications/ClawTank.app`。经过公证并使用 Developer ID 签名的构建可正常打开，参见 [docs/releasing.md](docs/releasing.md)。
4. ClawTank 位于**菜单栏**（显示器图标）。设置窗口会引导你完成：
   - **屏幕录制：** 让客户端看到你的屏幕。
   - **辅助功能：** 让客户端的键盘和鼠标操纵 Mac。
   - **ClawTank 密码：** 这是在 RDP 客户端里输入的密码，不是你的 Mac 密码。

随后设置窗口会显示可供连接的地址、用户名和证书指纹。随时可从**菜单 → 设置向导…**重新打开。

## 连接

使用 ClawTank 菜单中显示的地址（**复制地址**）、你的 ClawTank 用户名（在设置中显示）和 ClawTank 密码。客户端与 Mac 必须在同一网络中，或二者都接入 Tailscale（见下文）。

<details open><summary><b>Windows（远程桌面连接）</b></summary>

1. 按 **Win+R**，输入 `mstsc`，回车。
2. **计算机：** 填入 Mac 的地址。点 **显示选项** 并填写 **用户名**。
3. 点 **连接**，输入你的 ClawTank 密码。
4. Windows 会警告证书。核对指纹与 ClawTank 设置向导中的一致，然后接受。勾选“不再询问”，以后便不会提示。
</details>

<details><summary><b>Mac（Windows App）</b></summary>

1. 从 Mac App Store 安装 **Windows App**。
2. 点 **+ → 添加电脑**。**电脑名称：** 填入 Mac 的地址。**用户账户：** 添加 ClawTank 用户名和密码。
3. 双击该电脑。提示：在该电脑的设置中开启 **针对 Retina 显示器优化**，文字会更清晰。

这是从 MacBook 使用 Mac mini 或 Mac Studio 的配置方式：桌面按 MacBook 窗口大小创建，文字与 MacBook 自身屏幕一样锐利。
</details>

<details><summary><b>iPad / iPhone / Android</b></summary>

1. 从 App Store 安装 **Windows App**（Android 上从 Google Play 安装 Microsoft 远程桌面 / Windows App）。
2. 点 **+ → 添加电脑**。填入 Mac 的地址、ClawTank 用户名和密码。
3. 点该电脑即可连接。
</details>

<details><summary><b>Linux（FreeRDP / Remmina）</b></summary>

```sh
xfreerdp3 /v:<address> /u:<username> /dynamic-resolution /gfx:avc420
```
或在 Remmina 中用相同地址和用户名添加一个 RDP 连接。
</details>

**从家里或办公室外访问：** 在 Mac 和设备上安装 [Tailscale](https://tailscale.com/download)，并登录同一账号。然后连接 **ClawTank → 设置 → 远程访问** 中显示的主机名。不要在路由器上转发 3389 端口。参见 [docs/remote-access.md](docs/remote-access.md)，其中也涵盖 Wake-on-LAN。

## 常见问题

**运行它安全吗？**
连接使用 TLS 加密并强制 NLA，因此在显示任何画面之前就会校验密码。默认只有局域网和 Tailscale 地址可以连接。5 分钟内 5 次登录失败会封锁该地址 5 分钟。每次尝试都记录在**菜单 → 连接日志…**中。密码保存在钥匙串中；临时构建则保存在 0600 权限的文件中。

**为什么需要屏幕录制和辅助功能？**
屏幕录制让 ClawTank 捕获屏幕并发送。辅助功能让它把客户端的键盘和鼠标转为真实输入。缺少辅助功能时，你只能观看、无法控制。ClawTank 从不录到磁盘。

**为什么用单独的密码而不是 macOS 账户？**
这样即使 RDP 密码泄露，也无法解锁你的 Mac、钥匙串或 `sudo`。可在 **设置 → 安全** 中修改。

**Mac 锁屏或在登录窗口时能连接吗？**
macOS 不允许应用截取锁屏画面：在有人的键盘上解锁 Mac 之前，客户端只能看到壁纸。常开的 Mac mini 可开启自动登录（FileVault 下不可用），重启后桌面即就绪。请权衡谁能物理接触到 Mac。Mac 锁屏时 ClawTank 菜单会显示状态。

**我只有 Mac。为什么不用 macOS 屏幕共享？**
屏幕共享在 Mac 之间很好用，其高性能模式在 Apple silicon 上使用硬件视频编码。当你还想要以下能力时，才需要 ClawTank：
- 桌面随客户端窗口调整大小，包括没有显示器或假显示器的无头 Mac
- 一台服务端服务所有设备：用你的 MacBook、Windows PC、iPad、Android 或 Linux 通过 Microsoft 的免费客户端连接同一台 Mac mini

我们尚未将 ClawTank 与高性能模式做基准对比，因此不声称更快。

**能同时多人连接吗？不同的 macOS 用户？**
一次一个 RDP 会话，显示已登录用户的桌面。公开的 macOS API 无法实现按 macOS 账户分离会话。

**为什么不在 Mac App Store 上架？**
ClawTank 需要的 API（输入注入、虚拟显示器）在沙盒化的 App Store 应用中不被允许。

**更新后 macOS 又要求权限。**
未签名（临时签名）构建每次发布都换用新的代码身份，于是 macOS 把每次更新都当作新应用。请在 **隐私与安全性 → 屏幕录制 / 辅助功能** 中重新启用 ClawTank（若存在旧条目请先移除）。用 Developer ID 签名的构建会保留权限。

**它会向外联网吗？**
不会。ClawTank 不主动发起任何网络连接。它只接受入站 RDP 连接，外加可选的 127.0.0.1 上本地 Agent API 调用。

## 故障排查

| 问题 | 尝试 |
|---|---|
| 客户端找不到 Mac / 超时 | 确认处于同一网络，并使用**复制地址**给出的地址。若 macOS 就 ClawTank 询问“是否接受传入网络连接？”，请选 **允许**（系统设置 → 网络 → 防火墙 → 选项）。确认菜单显示“就绪”。 |
| “你的凭据无效” | 用 **ClawTank** 用户名和密码，而非 Mac 账户。从菜单或设置向导复制。5 次失败后等 5 分钟。 |
| 从另一网络连接被拒 | 按设计仅限局域网。请用 Tailscale（[指南](docs/remote-access.md)）。 |
| 每次都出现证书警告 | 核对设置向导中的指纹后，勾选“不再询问”接受一次。 |
| 只看到壁纸 | Mac 已锁屏。在键盘上解锁。 |
| 看得到但控制不了 | 给 ClawTank 授予**辅助功能**（系统设置 → 隐私与安全性 → 辅助功能），然后重新连接。 |
| 黑屏 | 授予**屏幕录制**，然后退出并重新打开 ClawTank。 |
| 没有声音 | 检查 **设置 → 通用 → 在客户端播放本机声音**，并在客户端设置中开启音频。 |
| 从 Windows 按 Ctrl+C 不复制 | 开启 **设置 → 通用 → 交换 Ctrl 与 ⌘**。 |
| Wi-Fi 下卡顿 | 降低 **设置 → 显示与画质**，或让 Mac 使用有线网络。菜单显示实时 fps 和往返延迟。 |
| 其他问题 | **菜单 → 导出诊断…** 会生成不含任何机密的 zip 包。请附到 [issue](https://github.com/HMAKT99/ClawTank/issues) 中。 |

## 已知限制

- 每个会话一台显示器：多显示器客户端会得到一个可调整大小的桌面。尚不支持 AVC444（全彩 4:4:4）；Retina 会话反而能提供清晰文字。
- 尚未公证，因此需要一次性的“仍要打开”步骤。仅提供 Apple silicon 构建。
- 尚无自动更新：请关注 GitHub 上的 [Releases](https://github.com/HMAKT99/ClawTank/releases)。
- 已验证的内容参见 [CHANGELOG.md](CHANGELOG.md) 和 [docs/testing.md](docs/testing.md)。

## 帮助测试 Beta 版

我们在寻找愿意在真实环境下试用 0.9 的人：Windows 和 Mac 客户端、iPad、无头 Mac mini、Wi-Fi 与 Tailscale。[Beta 测试指南](docs/beta-testing.md)是一份简短脚本，每节约需 5–15 分钟。请用 [Beta 测试报告](https://github.com/HMAKT99/ClawTank/issues/new?template=beta_report.yml)表单汇报每个结果，包括通过的结果。

## 文档

- [使用 Tailscale 远程访问](docs/remote-access.md)
- [Agent API 与 MCP 服务端](docs/agent-api.md)
- [架构](docs/architecture.md) 与 [设计决策](docs/decisions.md)
- [测试记录](docs/testing.md) 与 [发布](docs/releasing.md)
- 全部文档：[docs/README.md](docs/README.md)

## 从源码构建

要求：macOS 14+、Xcode 16+、Rust（stable，通过 rustup）、`brew install xcodegen swiftlint`。

```sh
make build        # Rust core + ClawTank.app (app/build/Build/Products/Release/)
make dev-signing  # one-time: a local signing identity so permissions survive rebuilds
make test         # cargo test + XCTest
make lint         # clippy -D warnings, rustfmt, swiftlint
make release      # versioned DMG + SHA256SUMS + release notes in dist/
```

在 Xcode 中开发：先运行 `make core project`，再打开 `app/ClawTank.xcodeproj`。架构：[docs/architecture.md](docs/architecture.md)。设计决策：[docs/decisions.md](docs/decisions.md)。

## 贡献

欢迎贡献。安装与约定（包括 clean-room 规则）见 [CONTRIBUTING.md](CONTRIBUTING.md)。请遵守[行为准则](CODE_OF_CONDUCT.md)。求助见 [SUPPORT.md](SUPPORT.md)。私下报告漏洞见 [SECURITY.md](SECURITY.md)。

## 许可

Apache-2.0。参见 [LICENSE](LICENSE) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。ClawTank 构建于 [IronRDP](https://github.com/Devolutions/IronRDP) 之上。
