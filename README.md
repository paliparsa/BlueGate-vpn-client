<div align="center">

**🇺🇸 English** &nbsp;/&nbsp; [🇨🇳 简体中文](docs/readme/README_zh.md) &nbsp;/&nbsp; [🇷🇺 Русский](docs/readme/README_ru.md) &nbsp;/&nbsp; [🇮🇷 فارسی](docs/readme/README_fa.md)

</div>
<br>

<p align="center"><img src="docs/images/logo.png" width="128" alt="BlueGate VPN"></p>

<h1 align="center">BlueGate VPN</h1>

<p align="center"><b>Unofficial project.</b> BlueGate VPN is an independent project. It is not made, owned, sponsored, or endorsed by Mozilla, and is not affiliated with Mozilla in any way. See the <a href="#disclaimer">disclaimer</a>.</p>

<div align="center">

[![Downloads](https://img.shields.io/github/downloads/paliparsa/BlueGate-vpn-client/total?style=flat-square&logo=github&label=Downloads)](https://github.com/paliparsa/BlueGate-vpn-client/releases)
[![Last Version](https://img.shields.io/github/v/release/paliparsa/BlueGate-vpn-client?style=flat-square&label=Version)](https://github.com/paliparsa/BlueGate-vpn-client/releases/latest)
[![License](https://img.shields.io/github/license/paliparsa/BlueGate-vpn-client?style=flat-square&label=License)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-blluegate-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/blluegate)

</div>

## What is BlueGate VPN?

**BlueGate VPN** is an open-source VPN app with three engines. **Mozilla** mode works with a Firefox Account and carries your traffic through Mozilla's servers, on **Fastly**'s infrastructure, over secure **HTTP/1.1, HTTP/2, and HTTP/3** tunnels. **BlueGate** mode uses your own profiles and subscriptions, or a BlueGate license. **Psiphon** mode (WARP and Psiphon routes) needs an active BlueGate license with Psiphon access enabled.

For **Android, Windows, macOS, and Linux**, with no ads.

<p align="center"><a href="https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/docs/screenshots/main.webp?v=2" target="_blank"><img src="docs/screenshots/main.webp?v=2" width="720" alt="BlueGate VPN"></a></p>

## 🚀 Main features

✈️ Cross-platform: Android, Windows, macOS, and Linux

📺 Android TV: works with the remote control

⭐ Very easy to use, with a simple interface

🆓 Mozilla mode: 50 GB a month for every Firefox Account

🌐 Mozilla's servers: choose a country with a ping test, or let the app pick the best server

⚡ Fast, stable connections over HTTP/1.1, HTTP/2, and HTTP/3

🦊 Looks like Firefox: connections to Mozilla start with Firefox's own TLS fingerprint (uTLS)

🔀 Smart routing (split tunneling): choose the sites and apps that skip the VPN

🧱 If your network blocks the connection: TLS fragmentation, upstream SOCKS5 proxy, and a [relay server](docs/relay/README.md)

💾 Backup and import: your accounts and settings in one file, for another device or a server

⚙️ Advanced connection options: IPv4, IPv6, or dual-stack, and a custom MTU

🔒 Encrypted DNS (DNS over HTTPS)

🌍 15 languages, including English, Persian, Chinese, and Russian

🌙 Light and dark themes

🛡 Open source, secure, and community-driven


🛡 BlueGate mode: VLESS/VMess/Trojan/Shadowsocks profiles and subscriptions (Xray engine), or a BlueGate license code from the shop — license configs are stored encrypted and cannot be copied out of the app

🧭 Psiphon mode: WARP, WARP → Psiphon, Psiphon → WARP, or Psiphon only, with a selectable Psiphon country and an always-automatic WARP exit country — needs a BlueGate license with Psiphon access; see [Psiphon / WARP](#psiphon--warp)

## Psiphon / WARP

The Psiphon capsule on the home screen opens two boxes: the Psiphon
country and Psiphon settings. Connecting always uses the main home
power button. Four routes are available — **WARP**, **WARP →
Psiphon**, **Psiphon → WARP**, and **Psiphon** — and the final exit
is the last name in the route. In Psiphon → WARP the country you pick
is only where the path starts; the app shows the actual final WARP
exit country after connecting. The WARP exit country itself is
always automatic and cannot be chosen.

This mode requires an active BlueGate license whose Psiphon access is
enabled; a trial or paid license without that access leaves it
locked. Shop catalog configs, when your license receives them, are
listed by name in Psiphon settings and cannot be copied out of the
app. On routes that use Psiphon, non-DNS UDP is dropped instead of
leaving the tunnel, so some calls and games may not work there.
Country availability depends on the network and is never guaranteed.
Technical details: [docs/aether-engine.md](docs/aether-engine.md).

## 📸 Screenshots

<p align="center">
<img src="docs/screenshots/phone_01.webp?v=2" width="240" alt="Home">&nbsp;&nbsp;
<img src="docs/screenshots/phone_02.webp?v=2" width="240" alt="Servers">&nbsp;&nbsp;
<img src="docs/screenshots/phone_03.webp?v=2" width="240" alt="Settings">
</p>

## 📥 Download

<table>
<thead>
<tr><th>System</th><th>Download</th></tr>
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

**Which file should I download?**

- **Android:** if you are not sure, take **Universal**; it installs on every phone and can be installed over a split APK of the same version. **ARMv8** is for most of today's phones and is smaller.
- **Windows:** **Setup** is a normal installer; **Portable** needs no install and runs from any folder.
- **Linux:** **App** for a Linux desktop (with a graphical environment); **Core** for a server (without a graphical environment, with a web panel).
- **A server, in Docker:** the core image from the same release tag. See [Docker](#docker).

## 💻 Install and update on Linux and macOS

> Windows and Android users don't need this section: take the installer from the "Download" table above.

```bash
curl -fsSL https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/install.sh | bash
```

### 🌐 Web panel

For Linux servers, BlueGate VPN has a **web panel** that opens in any browser and has everything the app has: managing accounts and data, choosing a server and testing delay, the connection test, the live log, and every setting.

<p align="center"><img src="docs/screenshots/web.webp?v=2" width="720" alt="Web panel"></p>

- **Panel address:** `http://SERVER-IP:10820/app/`, with a username and password. The exact address is shown at the end of the install.
- **Proxy:** SOCKS5 and HTTP on port `10810`, with a username and password of its own.

### ⌨️ Managing from the terminal

On the server, run `sudo bluegate-vpn` to open the management menu:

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

## OpenWrt routers

To install on an OpenWrt router, see the [OpenWrt guide](docs/OPENWRT.md).

## Docker

The Linux core (the proxy and the web panel) is also a container image. A release tag `vX.Y.Z`, the same tag as the downloads above, publishes `ghcr.io/<owner>/<repository>:<version>`, plus the `v` form, the major and minor, and `latest`. The owner and repository are the GitHub repository that runs the workflow. The example uses this repository's name.

```bash
docker run -d --name bluegate-vpn --restart unless-stopped \
  -p 10820:10820 -p 127.0.0.1:10810:10810 \
  -v bluegate-vpn:/var/lib/bluegate-vpn \
  ghcr.io/paliparsa/bluegate-vpn-client:latest
```

The first start prints a panel login and a proxy login. Accounts and settings stay in the `bluegate-vpn` volume. See the [Docker guide](docs/DOCKER.md).

## Known limitations

<details>
<summary>What Mozilla's servers do not carry</summary>

- **TCP:** ports 80, 443, 8080, and 8443 only. Other ports, such as mail (25, 465, 587, 993) and SSH (22), are refused. Git over SSH to GitHub is the exception: it goes through port 443 by itself.
- **UDP:** ports 80, 443, 3478, 8080, 8443, and 49152-65534 only. Calls and games on other ports do not go through. Browsers and most apps work normally.

</details>

## Special thanks

Our sincere thanks to **Mozilla** and **Fastly**. Mozilla has always stood for a free, open, and private internet, and Fastly's fast and reliable network reaches people all over the world. This project stands on their work, and we are deeply grateful for it. Neither is involved in this project; see the [disclaimer](#disclaimer).

## Acknowledgements

BlueGate VPN is built on the work of these open-source projects:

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

Thanks also to everyone who has contributed to this project, by reporting a problem, testing a build, sharing an idea, or helping other users.

## Privacy

What the app stores, what it sends where, and how the three engines
differ: [PRIVACY.md](PRIVACY.md) (Persian:
[docs/readme/PRIVACY_fa.md](docs/readme/PRIVACY_fa.md)).

## Disclaimer

This app is an independent, unofficial client, made and maintained by its own developer. It is not a Mozilla product: Mozilla did not make it, does not own, sponsor, or endorse it, and has no part in its development or support. Questions and problems about the app belong in this repository, not with Mozilla.

You sign in with your own Mozilla account. The account's terms, data limit, and availability are set by Mozilla. Your password and sign-in tokens stay on your device.

Psiphon mode is likewise independent: this app is not made, owned, sponsored, or endorsed by Psiphon Inc. or Cloudflare, and WARP/Psiphon country availability is not guaranteed.
