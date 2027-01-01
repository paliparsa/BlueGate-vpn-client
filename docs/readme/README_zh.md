<div align="center">

[🇺🇸 English](../../README.md) &nbsp;/&nbsp; [🇮🇷 فارسی](README_fa.md) &nbsp;/&nbsp; **🇨🇳 简体中文** &nbsp;/&nbsp; [🇷🇺 Русский](README_ru.md)

</div>
<br>

<p align="center"><img src="../images/logo.png" width="128" alt="BlueGate VPN"></p>

<h1 align="center">BlueGate VPN</h1>

<p align="center"><b>非官方项目。</b> BlueGate VPN 是一个独立项目，并非由 Mozilla 开发、拥有、赞助或认可，与 Mozilla 没有任何关联。参见<a href="#免责声明">免责声明</a>。</p>

<div align="center">

[![Downloads](https://img.shields.io/github/downloads/paliparsa/BlueGate-vpn-client/total?style=flat-square&logo=github&label=Downloads)](https://github.com/paliparsa/BlueGate-vpn-client/releases)
[![Last Version](https://img.shields.io/github/v/release/paliparsa/BlueGate-vpn-client?style=flat-square&label=Version)](https://github.com/paliparsa/BlueGate-vpn-client/releases/latest)
[![License](https://img.shields.io/github/license/paliparsa/BlueGate-vpn-client?style=flat-square&label=License)](../../LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-blluegate-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/blluegate)

</div>

## BlueGate VPN 是什么？

**BlueGate VPN** 是一款开源 VPN 应用，带有三个引擎。**Mozilla** 模式使用 Firefox 账户（Firefox Account）登录，通过 Mozilla 的服务器、基于 **Fastly** 的基础设施，以安全的 **HTTP/1.1、HTTP/2 和 HTTP/3** 隧道传输你的流量。**BlueGate** 模式使用你自己的配置文件和订阅，或 BlueGate 许可证。**Psiphon** 模式（WARP 和 Psiphon 路由）需要已启用 Psiphon 访问权限的有效 BlueGate 许可证。

支持 **Android、Windows、macOS 和 Linux**，无广告。

<p align="center"><a href="https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/docs/screenshots/main.webp?v=2" target="_blank"><img src="../screenshots/main.webp?v=2" width="720" alt="BlueGate VPN"></a></p>

## 🚀 主要功能

✈️ 跨平台：Android、Windows、macOS 和 Linux

📺 Android TV：可用遥控器操作

⭐ 非常易用，界面简单

🆓 Mozilla 模式：每个 Firefox 账户每月 50 GB

🌐 Mozilla 服务器：通过 ping 测试选择国家，或让应用选择最佳服务器

⚡ 通过 HTTP/1.1、HTTP/2 和 HTTP/3 实现快速、稳定的连接

🦊 看起来像 Firefox：与 Mozilla 的连接以 Firefox 自己的 TLS 指纹（uTLS）开始

🔀 智能路由（分流）：选择绕过 VPN 的网站和应用

🧱 如果你的网络封锁连接：TLS 分片、上游 SOCKS5 代理和[中继服务器](../relay/README.md)

💾 备份与导入：你的账户和设置在一个文件中，可用于另一台设备或服务器

⚙️ 高级连接选项：IPv4、IPv6 或双栈，以及自定义 MTU

🔒 加密 DNS（DNS over HTTPS）

🌍 15 种语言，包括英语、波斯语、中文和俄语

🌙 浅色和深色主题

🛡 开源、安全、社区驱动

🛡 BlueGate 模式：VLESS/VMess/Trojan/Shadowsocks 配置文件和订阅（Xray 引擎），或商店的 BlueGate 许可证代码——许可证配置以加密形式存储，无法从应用中复制出来

🧭 Psiphon 模式：WARP、WARP → Psiphon、Psiphon → WARP 或仅 Psiphon，可选择 Psiphon 国家，WARP 出口国家始终自动——需要具有 Psiphon 访问权限的 BlueGate 许可证；参见 [Psiphon / WARP](#psiphon--warp)

## Psiphon / WARP

主屏幕上的 Psiphon 胶囊会打开两个框：Psiphon 国家和 Psiphon 设置。连接始终使用主屏幕的主电源按钮。共有四条路由——**WARP**、**WARP → Psiphon**、**Psiphon → WARP** 和 **Psiphon**——最终出口是路由中的最后一个名称。在 Psiphon → WARP 中，你选择的国家只是路径的起点；应用会在连接后显示实际的最终 WARP 出口国家。WARP 出口国家本身始终是自动的，无法选择。

此模式需要已启用 Psiphon 访问权限的有效 BlueGate 许可证；没有该访问权限的试用或付费许可证会使其保持锁定。当你的许可证收到商店目录配置时，它们会按名称列在 Psiphon 设置中，无法从应用中复制出来。在使用 Psiphon 的路由上，非 DNS 的 UDP 会被丢弃而不是离开隧道，因此某些通话和游戏在那里可能无法工作。国家可用性取决于网络，永不保证。技术细节：[docs/aether-engine.md](../aether-engine.md)。

## 📸 截图

<p align="center">
<img src="../screenshots/phone_01.webp?v=2" width="240" alt="主页">&nbsp;&nbsp;
<img src="../screenshots/phone_02.webp?v=2" width="240" alt="服务器">&nbsp;&nbsp;
<img src="../screenshots/phone_03.webp?v=2" width="240" alt="设置">
</p>

## 📥 下载

<table>
<thead>
<tr><th>系统</th><th>下载</th></tr>
</thead>
<tbody>
<tr><td>Android</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-universal.apk"><img src="https://img.shields.io/badge/APK-Universal-1a7f37?logo=android&logoColor=white" alt="APK Universal"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-arm64-v8a.apk"><img src="https://img.shields.io/badge/APK-ARMv8-2da44e?logo=android&logoColor=white" alt="APK ARMv8"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-armeabi-v7a.apk"><img src="https://img.shields.io/badge/APK-ARMv7-4ac26b?logo=android&logoColor=white" alt="APK ARMv7"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-x86_64.apk"><img src="https://img.shields.io/badge/APK-x64-6fdd8b?logo=android&logoColor=white" alt="APK x64"></a></td></tr>
<tr><td>Android TV</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-universal.apk"><img src="https://img.shields.io/badge/APK-Universal-1a7f37?logo=android&logoColor=white" alt="APK Universal"></a></td></tr>
<tr><td>Windows</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Windows-Setup-x64.exe"><img src="https://img.shields.io/badge/Setup-x64-0550ae?logo=windows&logoColor=white" alt="Setup x64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Windows-x64.zip"><img src="https://img.shields.io/badge/Portable-x64-0969da" alt="Portable x64"></a></td></tr>
<tr><td>macOS</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-macOS.dmg"><img src="https://img.shields.io/badge/DMG-Universal-24292f?logo=apple&logoColor=white" alt="DMG Universal"></a></td></tr>
<tr><td rowspan="2">Linux</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Linux-amd64.tar.gz"><img src="https://img.shields.io/badge/App-amd64-e36209?logo=linux&logoColor=white" alt="App amd64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Linux-arm64.tar.gz"><img src="https://img.shields.io/badge/App-ARM64-e36209?logo=linux&logoColor=white" alt="App ARM64"></a></td></tr>
<tr><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/bluegate-vpn-core-linux-amd64.tar.gz"><img src="https://img.shields.io/badge/Core-amd64-f0883e?logo=linux&logoColor=white" alt="Core amd64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/bluegate-vpn-core-linux-arm64.tar.gz"><img src="https://img.shields.io/badge/Core-ARM64-f6a35e?logo=linux&logoColor=white" alt="Core ARM64"></a></td></tr>
</tbody>
</table>

**我应该下载哪个文件？**

- **Android：** 如果不确定，选择 **Universal**；它可安装在每部手机上，也可以覆盖安装在同一版本的 split APK 之上。**ARMv8** 适用于当今大多数手机，体积更小。
- **Windows：** **Setup** 是普通安装程序；**Portable** 无需安装，可从任何文件夹运行。Windows 安装指南：[docs/install-windows.md](../install-windows.md)。
- **Linux：** **App** 用于 Linux 桌面（带图形环境）；**Core** 用于服务器（无图形环境，带 Web 面板）。
- **服务器，Docker 中：** 来自同一发布标签的核心镜像。参见 [Docker](#docker)。

更新发布在 Telegram 频道 [BgVPNUp](https://t.me/BgVPNUp)。

## 💻 在 Linux 和 macOS 上安装与更新

> Windows 和 Android 用户不需要本节：从上面的“下载”表格中获取安装程序。

```bash
curl -fsSL https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/install.sh | bash
```

### 🌐 Web 面板

对于 Linux 服务器，BlueGate VPN 有一个 **Web 面板**，可在任何浏览器中打开，包含应用的全部功能：管理账户和数据、选择服务器和测试延迟、连接测试、实时日志和所有设置。

<p align="center"><img src="../screenshots/web.webp?v=2" width="720" alt="Web 面板"></p>

- **面板地址：** `http://SERVER-IP:10820/app/`，带有用户名和密码。确切地址会在安装结束时显示。
- **代理：** 端口 `10810` 上的 SOCKS5 和 HTTP，带有自己的用户名和密码。

### ⌨️ 从终端管理

在服务器上运行 `sudo bluegate-vpn` 打开管理菜单：

```text
$ sudo bluegate-vpn

  BlueGate VPN
  ────────────────────────────────────────────────────────────────────────────
    Service     ● running
    Autostart   on
  ────────────────────────────────────────────────────────────────────────────
   0) Exit
  ────────────────────────────────────────────────────────────────────────────
   1) Update                                   bluegate-vpn update
   2) Uninstall                                bluegate-vpn uninstall
  ────────────────────────────────────────────────────────────────────────────
   3) Set panel login                          bluegate-vpn panel
   4) View panel info                          bluegate-vpn panel-info
  ────────────────────────────────────────────────────────────────────────────
   5) Status                                   bluegate-vpn status
   6) Start                                    bluegate-vpn start
   7) Stop                                     bluegate-vpn stop
   8) Restart                                  bluegate-vpn restart
   9) Show the log                             bluegate-vpn logs
  ────────────────────────────────────────────────────────────────────────────
  10) Enable autostart                         bluegate-vpn enable
  11) Disable autostart                        bluegate-vpn disable
  ────────────────────────────────────────────────────────────────────────────
  12) Add a Firefox Account                    bluegate-vpn add-account
  13) List the accounts                        bluegate-vpn list-accounts
  ────────────────────────────────────────────────────────────────────────────
  Enter a number [0-13]:
```

## OpenWrt 路由器

要在 OpenWrt 路由器上安装，请参见 [OpenWrt 指南](../OPENWRT.md)。

## Docker

Linux 核心（代理和 Web 面板）也是一个容器镜像。发布标签 `vX.Y.Z`（与上面的下载相同的标签）会发布 `ghcr.io/<owner>/<repository>:<version>`，以及 `v` 形式、主版本和次版本，以及 `latest`。所有者和仓库是运行 workflow 的 GitHub 仓库。示例使用本仓库的名称。

```bash
docker run -d --name bluegate-vpn --restart unless-stopped \
  -p 10820:10820 -p 127.0.0.1:10810:10810 \
  -v bluegate-vpn:/var/lib/bluegate-vpn \
  ghcr.io/paliparsa/bluegate-vpn-client:latest
```

首次启动会打印面板登录和代理登录。账户和设置保留在 `bluegate-vpn` 卷中。参见 [Docker 指南](../DOCKER.md)。

## 已知限制

<details>
<summary>Mozilla 服务器不承载的内容</summary>

- **TCP：** 仅端口 80、443、8080 和 8443。其他端口，如邮件（25、465、587、993）和 SSH（22），会被拒绝。Git 通过 SSH 到 GitHub 是例外：它本身通过端口 443。
- **UDP：** 仅端口 80、443、3478、8080、8443 和 49152-65534。其他端口上的通话和游戏无法通过。浏览器和大多数应用可正常工作。

</details>

## 特别感谢

我们衷心感谢 **Mozilla** 和 **Fastly**。Mozilla 一直主张自由、开放和私密的互联网，Fastly 快速可靠的网络覆盖全球各地的人们。本项目建立在他们的工作之上，我们深表感激。两者都未参与本项目；参见[免责声明](#免责声明)。

## 致谢

BlueGate VPN 建立在这些开源项目的工作之上：

- [Flutter](https://flutter.dev)
- [Go](https://go.dev)
- [quic-go](https://github.com/quic-go/quic-go)
- [uTLS](https://github.com/refraction-networking/utls)
- [sing-tun](https://github.com/SagerNet/sing-tun)
- [gVisor](https://gvisor.dev)
- [Aether](https://github.com/CluvexStudio/Aether)
- [hev-socks5-tunnel](https://github.com/heiher/hev-socks5-tunnel)
- [Iran-v2ray-rules](https://github.com/Chocolate4U/Iran-v2ray-rules)
- [v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat)
- [iran-hosted-domains](https://github.com/bootmortis/iran-hosted-domains)

也感谢每一位为本项目做出贡献的人：报告问题、测试构建、分享想法或帮助其他用户。

## 隐私

应用存储什么、将什么发送到哪里，以及三个引擎有何不同：[PRIVACY.md](../../PRIVACY.md)。

## 免责声明

本应用是由其自己的开发者制作和维护的独立、非官方客户端。它不是 Mozilla 的产品：Mozilla 没有制作它，不拥有、赞助或认可它，也不参与其开发或支持。有关应用的问题和故障属于本仓库，而非 Mozilla。

你使用自己的 Mozilla 账户登录。账户条款、数据上限和可用性由 Mozilla 设定。你的密码和登录令牌保留在你的设备上。

Psiphon 模式同样独立：本应用并非由 Psiphon Inc. 或 Cloudflare 开发、拥有、赞助或认可，WARP/Psiphon 国家可用性不作保证。
