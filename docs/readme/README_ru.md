<div align="center">

[🇺🇸 English](../../README.md) &nbsp;/&nbsp; [🇮🇷 فارسی](README_fa.md) &nbsp;/&nbsp; [🇨🇳 简体中文](README_zh.md) &nbsp;/&nbsp; **🇷🇺 Русский**

</div>
<br>

<p align="center"><img src="../images/logo.png" width="128" alt="BlueGate VPN"></p>

<h1 align="center">BlueGate VPN</h1>

<p align="center"><b>Неофициальный проект.</b> BlueGate VPN — независимый проект. Он не создан Mozilla, не принадлежит ей, не спонсируется и не одобрен ею и никак не связан с Mozilla. См. <a href="#отказ-от-ответственности">отказ от ответственности</a>.</p>

<div align="center">

[![Downloads](https://img.shields.io/github/downloads/paliparsa/BlueGate-vpn-client/total?style=flat-square&logo=github&label=Downloads)](https://github.com/paliparsa/BlueGate-vpn-client/releases)
[![Last Version](https://img.shields.io/github/v/release/paliparsa/BlueGate-vpn-client?style=flat-square&label=Version)](https://github.com/paliparsa/BlueGate-vpn-client/releases/latest)
[![License](https://img.shields.io/github/license/paliparsa/BlueGate-vpn-client?style=flat-square&label=License)](../../LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-blluegate-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/blluegate)

</div>

## Что такое BlueGate VPN?

**BlueGate VPN** — VPN-приложение с открытым исходным кодом и тремя движками. Режим **Mozilla** работает с аккаунтом Firefox (Firefox Account) и передаёт ваш трафик через серверы Mozilla, на инфраструктуре **Fastly**, по защищённым туннелям **HTTP/1.1, HTTP/2 и HTTP/3**. Режим **BlueGate** использует ваши собственные профили и подписки или лицензию BlueGate. Для режима **Psiphon** (маршруты WARP и Psiphon) нужна активная лицензия BlueGate с включённым доступом Psiphon.

Для **Android, Windows, macOS и Linux**, без рекламы.

<p align="center"><a href="https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/docs/screenshots/main.webp?v=2" target="_blank"><img src="../screenshots/main.webp?v=2" width="720" alt="BlueGate VPN"></a></p>

## 🚀 Основные возможности

✈️ Кроссплатформенность: Android, Windows, macOS и Linux

📺 Android TV: работает с пультом

⭐ Очень прост в использовании, с понятным интерфейсом

🆓 Режим Mozilla: 50 ГБ в месяц на каждый аккаунт Firefox

🌐 Серверы Mozilla: выберите страну по тесту пинга или позвольте приложению выбрать лучший сервер

⚡ Быстрые и стабильные соединения по HTTP/1.1, HTTP/2 и HTTP/3

🦊 Выглядит как Firefox: соединения с Mozilla начинаются с TLS-отпечатка самого Firefox (uTLS)

🔀 Умная маршрутизация (split tunneling): выберите сайты и приложения, которые идут мимо VPN

🧱 Если ваша сеть блокирует соединение: фрагментация TLS, вышестоящий SOCKS5-прокси и [relay-сервер](../relay/README.md)

💾 Резервная копия и импорт: ваши аккаунты и настройки в одном файле, для другого устройства или сервера

⚙️ Расширенные параметры соединения: IPv4, IPv6 или dual-stack и свой MTU

🔒 Шифрованный DNS (DNS over HTTPS)

🌍 15 языков, включая английский, персидский, китайский и русский

🌙 Светлая и тёмная темы

🛡 Открытый исходный код, безопасность и сообщество

🛡 Режим BlueGate: профили и подписки VLESS/VMess/Trojan/Shadowsocks (движок Xray) или код лицензии BlueGate из магазина — конфиги лицензии хранятся зашифрованными и не могут быть скопированы из приложения

🧭 Режим Psiphon: WARP, WARP → Psiphon, Psiphon → WARP или только Psiphon, с выбираемой страной Psiphon и всегда автоматической страной выхода WARP — нужна лицензия BlueGate с доступом Psiphon; см. [Psiphon / WARP](#psiphon--warp)

## Psiphon / WARP

Капсула Psiphon на главном экране открывает два блока: страну Psiphon и настройки Psiphon. Подключение всегда выполняется главной кнопкой питания на главном экране. Доступны четыре маршрута — **WARP**, **WARP → Psiphon**, **Psiphon → WARP** и **Psiphon**, — и конечный выход — последнее имя в маршруте. В Psiphon → WARP выбранная вами страна — это только начало пути; приложение показывает фактическую конечную страну выхода WARP после подключения. Сама страна выхода WARP всегда автоматическая и не может быть выбрана.

Для этого режима нужна активная лицензия BlueGate с включённым доступом Psiphon; пробная или платная лицензия без такого доступа оставляет его заблокированным. Конфиги каталога магазина, когда ваша лицензия их получает, перечислены по именам в настройках Psiphon и не могут быть скопированы из приложения. На маршрутах с Psiphon не-DNS UDP отбрасывается вместо выхода из туннеля, поэтому некоторые звонки и игры там могут не работать. Доступность стран зависит от сети и никогда не гарантируется. Технические детали: [docs/aether-engine.md](../aether-engine.md).

## 📸 Скриншоты

<p align="center">
<img src="../screenshots/phone_01.webp?v=2" width="240" alt="Главная">&nbsp;&nbsp;
<img src="../screenshots/phone_02.webp?v=2" width="240" alt="Серверы">&nbsp;&nbsp;
<img src="../screenshots/phone_03.webp?v=2" width="240" alt="Настройки">
</p>

## 📥 Скачать

<table>
<thead>
<tr><th>Система</th><th>Скачать</th></tr>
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

**Какой файл скачать?**

- **Android:** если не уверены, берите **Universal**; он устанавливается на любой телефон и может быть установлен поверх split APK той же версии. **ARMv8** — для большинства современных телефонов и меньше по размеру.
- **Windows:** **Setup** — обычный установщик; **Portable** не требует установки и запускается из любой папки. Руководство по установке на Windows: [docs/install-windows.md](../install-windows.md).
- **Linux:** **App** — для рабочего стола Linux (с графическим окружением); **Core** — для сервера (без графического окружения, с веб-панелью).
- **Сервер, в Docker:** образ ядра из того же тега релиза. См. [Docker](#docker).

Обновления публикуются в Telegram-канале [BgVPNUp](https://t.me/BgVPNUp).

## 💻 Установка и обновление на Linux и macOS

> Пользователям Windows и Android этот раздел не нужен: возьмите установщик из таблицы «Скачать» выше.

```bash
curl -fsSL https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/install.sh | bash
```

### 🌐 Веб-панель

Для серверов Linux у BlueGate VPN есть **веб-панель**, которая открывается в любом браузере и содержит всё, что есть в приложении: управление аккаунтами и данными, выбор сервера и тест задержки, тест соединения, живой лог и все настройки.

<p align="center"><img src="../screenshots/web.webp?v=2" width="720" alt="Веб-панель"></p>

- **Адрес панели:** `http://SERVER-IP:10820/app/`, с именем пользователя и паролем. Точный адрес показывается в конце установки.
- **Прокси:** SOCKS5 и HTTP на порту `10810`, со своим именем пользователя и паролем.

### ⌨️ Управление из терминала

На сервере выполните `sudo bluegate-vpn`, чтобы открыть меню управления:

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

## Роутеры OpenWrt

Для установки на роутер OpenWrt см. [руководство OpenWrt](../OPENWRT.md).

## Docker

Ядро Linux (прокси и веб-панель) — это также образ контейнера. Тег релиза `vX.Y.Z`, тот же тег, что и загрузки выше, публикует `ghcr.io/<owner>/<repository>:<version>`, плюс форму с `v`, мажорную и минорную версии и `latest`. Владелец и репозиторий — это репозиторий GitHub, который запускает workflow. В примере используется имя этого репозитория.

```bash
docker run -d --name bluegate-vpn --restart unless-stopped \
  -p 10820:10820 -p 127.0.0.1:10810:10810 \
  -v bluegate-vpn:/var/lib/bluegate-vpn \
  ghcr.io/paliparsa/bluegate-vpn-client:latest
```

Первый запуск печатает логин панели и логин прокси. Аккаунты и настройки остаются в volume `bluegate-vpn`. См. [руководство Docker](../DOCKER.md).

## Известные ограничения

<details>
<summary>Что серверы Mozilla не пропускают</summary>

- **TCP:** только порты 80, 443, 8080 и 8443. Другие порты, такие как почта (25, 465, 587, 993) и SSH (22), отклоняются. Исключение — Git по SSH к GitHub: он сам идёт через порт 443.
- **UDP:** только порты 80, 443, 3478, 8080, 8443 и 49152-65534. Звонки и игры на других портах не проходят. Браузеры и большинство приложений работают нормально.

</details>

## Особая благодарность

Наша искренняя благодарность **Mozilla** и **Fastly**. Mozilla всегда выступала за свободный, открытый и приватный интернет, а быстрая и надёжная сеть Fastly достигает людей по всему миру. Этот проект стоит на их работе, и мы глубоко им благодарны. Ни одна из них не участвует в этом проекте; см. [отказ от ответственности](#отказ-от-ответственности).

## Благодарности

BlueGate VPN построен на работе этих проектов с открытым исходным кодом:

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

Спасибо также всем, кто внёс вклад в этот проект: сообщил о проблеме, протестировал сборку, поделился идеей или помог другим пользователям.

## Конфиденциальность

Что приложение хранит, что и куда отправляет и чем отличаются три движка: [PRIVACY.md](../../PRIVACY.md).

## Отказ от ответственности

Это приложение — независимый, неофициальный клиент, созданный и поддерживаемый его собственным разработчиком. Это не продукт Mozilla: Mozilla не создавала его, не владеет им, не спонсирует и не одобряет его и не участвует в его разработке или поддержке. Вопросы и проблемы с приложением относятся к этому репозиторию, а не к Mozilla.

Вы входите со своим аккаунтом Mozilla. Условия аккаунта, лимит данных и доступность устанавливает Mozilla. Ваш пароль и токены входа остаются на вашем устройстве.

Режим Psiphon также независим: это приложение не создано, не принадлежит, не спонсируется и не одобрено Psiphon Inc. или Cloudflare, а доступность стран WARP/Psiphon не гарантируется.
