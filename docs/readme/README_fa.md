<div align="center" dir="ltr">

[🇺🇸 English](../../README.md) &nbsp;/&nbsp; **🇮🇷 فارسی** &nbsp;/&nbsp; [🇨🇳 简体中文](README_zh.md) &nbsp;/&nbsp; [🇷🇺 Русский](README_ru.md)

</div>
<br>

<p align="center"><img src="../images/logo.png" width="128" alt="BlueGate VPN"></p>

<h1 align="center">BlueGate VPN</h1>

<p align="center" dir="rtl"><b>پروژه غیررسمی.</b> &rlm;BlueGate VPN یک پروژه مستقل است. موزیلا آن را نساخته، مالک آن نیست، از آن حمایت نمی‌کند، آن را تایید نکرده و هیچ ارتباطی با آن ندارد. <a href="#سلب-مسئولیت">سلب مسئولیت</a> را ببینید.</p>

<div align="center">

[![Downloads](https://img.shields.io/github/downloads/paliparsa/BlueGate-vpn-client/total?style=flat-square&logo=github&label=Downloads)](https://github.com/paliparsa/BlueGate-vpn-client/releases)
[![Last Version](https://img.shields.io/github/v/release/paliparsa/BlueGate-vpn-client?style=flat-square&label=Version)](https://github.com/paliparsa/BlueGate-vpn-client/releases/latest)
[![License](https://img.shields.io/github/license/paliparsa/BlueGate-vpn-client?style=flat-square&label=License)](../../LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-blluegate-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/blluegate)

</div>

<div dir="rtl">

## &rlm;BlueGate VPN چیست؟

&rlm;**BlueGate VPN** یک اپ VPN متن‌باز با سه موتور است. حالت **Mozilla** با حساب فایرفاکس (Firefox Account) کار می‌کند و ترافیک شما را از سرورهای موزیلا، روی زیرساخت **Fastly**، با تونل‌های امن **HTTP/1.1، ‏HTTP/2 و HTTP/3** عبور می‌دهد. حالت **BlueGate** از پروفایل‌ها و اشتراک‌های خودتان، یا یک لایسنس BlueGate استفاده می‌کند. حالت **Psiphon** (مسیرهای WARP و Psiphon) به یک لایسنس فعال BlueGate با دسترسی Psiphon نیاز دارد.

برای **اندروید، ویندوز، مک و لینوکس**، بدون تبلیغات.

<p align="center"><a href="https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/docs/screenshots/main.webp?v=2" target="_blank"><img src="../screenshots/main.webp?v=2" width="720" alt="BlueGate VPN"></a></p>

## 🚀 امکانات اصلی

✈️ چندپلتفرمی: اندروید، ویندوز، مک و لینوکس

📺 اندروید TV: قابل استفاده با کنترل تلویزیون

⭐ استفاده بسیار آسان با رابط کاربری ساده

&rlm;🆓 حالت Mozilla: هر حساب فایرفاکس ماهی ۵۰ گیگابایت

🌐 سرورهای موزیلا: انتخاب کشور با تست پینگ، یا انتخاب خودکار بهترین سرور

⚡ اتصال سریع و پایدار با HTTP/1.1، ‏HTTP/2 و HTTP/3

🦊 شبیه فایرفاکس: اتصال به موزیلا با اثر انگشت TLS خود فایرفاکس (uTLS) شروع می‌شود

🔀 مسیریابی هوشمند (split tunneling): انتخاب سایت‌ها و اپ‌هایی که از VPN رد نمی‌شوند

🧱 اگر شبکه‌تان اتصال را مسدود می‌کند: تکه‌تکه‌کردن TLS ‏(TLS fragmentation)، پروکسی SOCKS5 بالادستی و [سرور relay](../relay/README.md)

💾 پشتیبان‌گیری و وارد کردن: حساب‌ها و تنظیمات شما در یک فایل، برای دستگاه یا سرور دیگر

⚙️ گزینه‌های پیشرفته اتصال: IPv4، ‏IPv6 یا هر دو (dual-stack) و MTU دلخواه

🔒 DNS رمزنگاری‌شده (DNS over HTTPS)

🌍 ۱۵ زبان، از جمله انگلیسی، فارسی، چینی و روسی

🌙 تم روشن و تیره

🛡 متن‌باز، امن و جامعه‌محور

&rlm;🛡 حالت BlueGate: پروفایل‌ها و اشتراک‌های VLESS/VMess/Trojan/Shadowsocks (موتور Xray)، یا کد لایسنس BlueGate از فروشگاه — کانفیگ‌های لایسنس رمزنگاری‌شده ذخیره می‌شوند و از اپ قابل کپی کردن نیستند

&rlm;🧭 حالت Psiphon: ‏WARP، ‏WARP → Psiphon، ‏Psiphon → WARP یا فقط Psiphon، با کشور قابل انتخاب برای Psiphon و کشور خروجی همیشه‌خودکار برای WARP — به لایسنس BlueGate با دسترسی Psiphon نیاز دارد؛ [Psiphon / WARP](#psiphon--warp) را ببینید

## Psiphon / WARP

کپسول Psiphon در صفحه اصلی دو باکس باز می‌کند: کشور Psiphon و تنظیمات Psiphon. اتصال همیشه با دکمه پاور اصلی صفحه اصلی انجام می‌شود. چهار مسیر در دسترس است — **WARP**، **WARP → Psiphon**، **Psiphon → WARP** و **Psiphon** — و خروجی نهایی آخرین نام در مسیر است. در Psiphon → WARP کشوری که انتخاب می‌کنید فقط جایی است که مسیر از آن شروع می‌شود؛ اپ کشور واقعی خروجی نهایی WARP را بعد از اتصال نشان می‌دهد. کشور خروجی WARP خودش همیشه خودکار است و قابل انتخاب نیست.

این حالت به یک لایسنس فعال BlueGate نیاز دارد که دسترسی Psiphon آن فعال باشد؛ لایسنس آزمایشی یا پولی بدون این دسترسی، آن را قفل نگه می‌دارد. کانفیگ‌های کاتالوگ فروشگاه، وقتی لایسنس شما آن‌ها را دریافت می‌کند، با نام در تنظیمات Psiphon فهرست می‌شوند و از اپ قابل کپی کردن نیستند. در مسیرهایی که از Psiphon استفاده می‌کنند، UDP غیر DNS به‌جای خروج از تونل حذف می‌شود، پس ممکن است بعضی تماس‌ها و بازی‌ها آنجا کار نکنند. در دسترس بودن کشورها به شبکه بستگی دارد و هرگز تضمین‌شده نیست. جزئیات فنی: [docs/aether-engine.md](../aether-engine.md).

## 📸 اسکرین‌شات‌ها

<p align="center">
<img src="../screenshots/phone_01.webp?v=2" width="240" alt="خانه">&nbsp;&nbsp;
<img src="../screenshots/phone_02.webp?v=2" width="240" alt="سرورها">&nbsp;&nbsp;
<img src="../screenshots/phone_03.webp?v=2" width="240" alt="تنظیمات">
</p>

## 📥 دانلود

<table>
<thead>
<tr><th>سیستم</th><th>دانلود</th></tr>
</thead>
<tbody>
<tr><td>اندروید</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-universal.apk"><img src="https://img.shields.io/badge/APK-Universal-1a7f37?logo=android&logoColor=white" alt="APK Universal"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-arm64-v8a.apk"><img src="https://img.shields.io/badge/APK-ARMv8-2da44e?logo=android&logoColor=white" alt="APK ARMv8"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-armeabi-v7a.apk"><img src="https://img.shields.io/badge/APK-ARMv7-4ac26b?logo=android&logoColor=white" alt="APK ARMv7"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-x86_64.apk"><img src="https://img.shields.io/badge/APK-x64-6fdd8b?logo=android&logoColor=white" alt="APK x64"></a></td></tr>
<tr><td>اندروید TV</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Android-universal.apk"><img src="https://img.shields.io/badge/APK-Universal-1a7f37?logo=android&logoColor=white" alt="APK Universal"></a></td></tr>
<tr><td>ویندوز</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Windows-Setup-x64.exe"><img src="https://img.shields.io/badge/Setup-x64-0550ae?logo=windows&logoColor=white" alt="Setup x64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Windows-x64.zip"><img src="https://img.shields.io/badge/Portable-x64-0969da" alt="Portable x64"></a></td></tr>
<tr><td>مک</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-macOS.dmg"><img src="https://img.shields.io/badge/DMG-Universal-24292f?logo=apple&logoColor=white" alt="DMG Universal"></a></td></tr>
<tr><td rowspan="2">لینوکس</td><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Linux-amd64.tar.gz"><img src="https://img.shields.io/badge/App-amd64-e36209?logo=linux&logoColor=white" alt="App amd64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/BlueGate-VPN-Linux-arm64.tar.gz"><img src="https://img.shields.io/badge/App-ARM64-e36209?logo=linux&logoColor=white" alt="App ARM64"></a></td></tr>
<tr><td><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/bluegate-vpn-core-linux-amd64.tar.gz"><img src="https://img.shields.io/badge/Core-amd64-f0883e?logo=linux&logoColor=white" alt="Core amd64"></a><br><a href="https://github.com/paliparsa/BlueGate-vpn-client/releases/latest/download/bluegate-vpn-core-linux-arm64.tar.gz"><img src="https://img.shields.io/badge/Core-ARM64-f6a35e?logo=linux&logoColor=white" alt="Core ARM64"></a></td></tr>
</tbody>
</table>

**کدام فایل را دانلود کنم؟**

- **اندروید:** اگر مطمئن نیستید، **Universal** را بگیرید؛ روی همه گوشی‌ها نصب می‌شود و می‌تواند روی APK تکه‌ای (split) همان نسخه نصب شود. **ARMv8** برای بیشتر گوشی‌های امروزی است و حجمش کمتر است.
- **ویندوز:** **Setup** یک نصب‌کننده معمولی است؛ **Portable** نیازی به نصب ندارد و از هر پوشه‌ای اجرا می‌شود. راهنمای نصب ویندوز: [docs/install-windows_fa.md](../install-windows_fa.md).
- **لینوکس:** **App** برای دسکتاپ لینوکس (با محیط گرافیکی)؛ **Core** برای سرور (بدون محیط گرافیکی، با پنل وب).
- **سرور، در Docker:** ایمیج هسته از همان تگ ریلیز. [Docker](#docker) را ببینید.

آپدیت‌ها در کانال تلگرام [BgVPNUp](https://t.me/BgVPNUp) منتشر می‌شوند.

## 💻 نصب و آپدیت روی لینوکس و مک

> کاربران ویندوز و اندروید به این بخش نیاز ندارند: نصب‌کننده را از جدول «دانلود» بالا بگیرید.

```bash
curl -fsSL https://raw.githubusercontent.com/paliparsa/BlueGate-vpn-client/main/install.sh | bash
```

### 🌐 پنل وب

برای سرورهای لینوکس، BlueGate VPN یک **پنل وب** دارد که در هر مرورگری باز می‌شود و همه‌چیز اپ را دارد: مدیریت حساب‌ها و داده‌ها، انتخاب سرور و تست تاخیر، تست اتصال، لاگ زنده و همه تنظیمات.

<p align="center"><img src="../screenshots/web.webp?v=2" width="720" alt="پنل وب"></p>

- **آدرس پنل:** `http://SERVER-IP:10820/app/`، با نام کاربری و رمز عبور. آدرس دقیق در پایان نصب نشان داده می‌شود.
- **پروکسی:** SOCKS5 و HTTP روی پورت `10810`، با نام کاربری و رمز عبور مخصوص خودش.

### ⌨️ مدیریت از ترمینال

روی سرور، `sudo bluegate-vpn` را اجرا کنید تا منوی مدیریت باز شود:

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

## روترهای OpenWrt

برای نصب روی روتر OpenWrt، [راهنمای OpenWrt](../OPENWRT.md) را ببینید.

## Docker

هسته لینوکس (پروکسی و پنل وب) یک ایمیج کانتینر هم هست. تگ ریلیز `vX.Y.Z`، همان تگ دانلودهای بالا، `ghcr.io/<owner>/<repository>:<version>` را منتشر می‌کند، به‌علاوه فرم `v`، نسخه اصلی و فرعی، و `latest`. مالک و ریپو همان ریپوی گیت‌هابی است که workflow را اجرا می‌کند. مثال از نام همین ریپو استفاده می‌کند.

```bash
docker run -d --name bluegate-vpn --restart unless-stopped \
  -p 10820:10820 -p 127.0.0.1:10810:10810 \
  -v bluegate-vpn:/var/lib/bluegate-vpn \
  ghcr.io/paliparsa/bluegate-vpn-client:latest
```

اولین اجرا یک ورود پنل و یک ورود پروکسی چاپ می‌کند. حساب‌ها و تنظیمات در volume ‏`bluegate-vpn` می‌مانند. [راهنمای Docker](../DOCKER.md) را ببینید.

## محدودیت‌های شناخته‌شده

<details>
<summary>سرورهای موزیلا چه چیزهایی را عبور نمی‌دهند</summary>

- **TCP:** فقط پورت‌های 80، 443، 8080 و 8443. پورت‌های دیگر، مثل ایمیل (25، 465، 587، 993) و SSH ‏(22)، رد می‌شوند. Git از راه SSH به گیت‌هاب استثناست: خودش از پورت 443 می‌رود.
- **UDP:** فقط پورت‌های 80، 443، 3478، 8080، 8443 و 49152-65534. تماس‌ها و بازی‌ها روی پورت‌های دیگر عبور نمی‌کنند. مرورگرها و بیشتر اپ‌ها عادی کار می‌کنند.

</details>

## تشکر ویژه

از **موزیلا** و **Fastly** صمیمانه تشکر می‌کنیم. موزیلا همیشه طرفدار اینترنت آزاد، باز و خصوصی بوده و شبکه سریع و قابل اعتماد Fastly به مردم سراسر جهان می‌رسد. این پروژه روی کار آن‌ها ایستاده و عمیقا سپاسگزارشان هستیم. هیچ‌کدام در این پروژه دخیل نیستند؛ [سلب مسئولیت](#سلب-مسئولیت) را ببینید.

## قدردانی

BlueGate VPN روی کار این پروژه‌های متن‌باز ساخته شده است:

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

همچنین از همه کسانی که به این پروژه کمک کرده‌اند تشکر می‌کنیم؛ با گزارش مشکل، تست یک بیلد، به اشتراک گذاشتن ایده یا کمک به کاربران دیگر.

## حریم خصوصی

اپ چه چیزی ذخیره می‌کند، چه چیزی را کجا می‌فرستد و سه موتور چه فرقی با هم دارند: [PRIVACY_fa.md](PRIVACY_fa.md) (انگلیسی: [PRIVACY.md](../../PRIVACY.md)).

## سلب مسئولیت

این اپ یک کلاینت مستقل و غیررسمی است که توسعه‌دهنده خودش آن را ساخته و نگه‌داری می‌کند. محصول موزیلا نیست: موزیلا آن را نساخته، مالک آن نیست، از آن حمایت نمی‌کند و آن را تایید نکرده و هیچ نقشی در توسعه یا پشتیبانی آن ندارد. سؤال‌ها و مشکلات مربوط به اپ به همین ریپو تعلق دارد، نه به موزیلا.

شما با حساب موزیلای خودتان وارد می‌شوید. شرایط حساب، سقف داده و در دسترس بودن آن را موزیلا تعیین می‌کند. رمز عبور و توکن‌های ورود شما روی دستگاه‌تان می‌مانند.

حالت Psiphon هم به همین ترتیب مستقل است: این اپ را Psiphon Inc. یا Cloudflare نساخته‌اند، مالک آن نیستند، از آن حمایت نمی‌کنند و آن را تایید نکرده‌اند و در دسترس بودن کشورهای WARP/Psiphon تضمین‌شده نیست.

</div>
