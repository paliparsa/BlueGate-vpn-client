"""Makes every icon of the program from the BlueGate logo.

The logo itself is text in the repository: tool/logo.b64 (base64 PNG,
512 px, transparent corners), because the icons are binary and the
repository is edited through text-only tooling. This script (needs
Pillow) renders every surface from it and writes, for each binary
target, a base64 mirror under tool/icons/<repo-relative path>.b64.
Builds never need Pillow: tool/decode_icons.py (standard library
only) decodes those mirrors back to the binary files, and the build
hooks (Gradle, CMake, scripts/build-*) run it before packaging.

Surfaces: Android adaptive + legacy launcher icons and the TV banner,
macOS icon set, Windows .ico (app, installer, core executable), Linux
app icon, the in-app logo (also embedded as base64 in
lib/ui/logo_data.dart, so the app shows the new logo even where no
hook ran), app and core tray icons (the logo with a state dot), the
web dashboard icon (also embedded base64 in the core), and the
documentation logo. The monochrome/status XML icons stay as they are
(system silhouettes).

Run from app/ after replacing tool/logo.b64:

    python tool/app_icons.py
"""
import base64
import io
import os

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HERE, '..')
ROOT = os.path.join(APP, '..')
CORE = os.path.join(ROOT, 'core')
RES = os.path.join(APP, 'android', 'app', 'src', 'main', 'res')
MIRRORS = os.path.join(HERE, 'icons')

DENSITY = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
WINDOWS_SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
MACOS_SIZES = [16, 32, 64, 128, 256, 512, 1024]
TRAY_SIZES = [16, 20, 24, 32, 48, 64]
# The logo's deep blue, for adaptive-icon backgrounds and the banner.
BLUE = (2, 32, 180, 255)

ADAPTIVE = '''<?xml version="1.0" encoding="utf-8"?>
<!-- The launcher icon on Android 8+: the logo over its blue;
     the launcher crops both layers to its own shape. On Android 13+
     with themed icons, the monochrome layer in the theme's colors.
     Made by tool/app_icons.py. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
'''


def load_logo():
    with open(os.path.join(HERE, 'logo.b64')) as f:
        raw = base64.b64decode(f.read())
    return Image.open(io.BytesIO(raw)).convert('RGBA')


def save(image, path, **kwargs):
    """Writes the binary target and its base64 mirror under tool/icons."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.save(path, **kwargs)
    mirror = os.path.join(MIRRORS, os.path.relpath(path, ROOT) + '.b64')
    os.makedirs(os.path.dirname(mirror), exist_ok=True)
    with open(path, 'rb') as f:
        encoded = base64.b64encode(f.read()).decode()
    with open(mirror, 'w', newline='\n') as f:
        for i in range(0, len(encoded), 76):
            f.write(encoded[i:i + 76] + '\n')


def save_bytes(data, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f:
        f.write(data)
    mirror = os.path.join(MIRRORS, os.path.relpath(path, ROOT) + '.b64')
    os.makedirs(os.path.dirname(mirror), exist_ok=True)
    encoded = base64.b64encode(data).decode()
    with open(mirror, 'w', newline='\n') as f:
        for i in range(0, len(encoded), 76):
            f.write(encoded[i:i + 76] + '\n')


def fitted(logo, size, share=1.0):
    """The logo's visible part, its larger side share of size, centered."""
    art = logo.crop(logo.getchannel('A').getbbox())
    scale = size * share / max(art.size)
    w, h = max(1, round(art.width * scale)), max(1, round(art.height * scale))
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    layer.alpha_composite(art.resize((w, h), Image.LANCZOS),
                          ((size - w) // 2, (size - h) // 2))
    return layer


def android(logo):
    for dpi, k in DENSITY.items():
        folder = os.path.join(RES, 'mipmap-' + dpi)
        px = round(108 * k)
        # Foreground inside the adaptive safe zone (the middle 72 dp).
        save(fitted(logo, px, 0.62),
             os.path.join(folder, 'ic_launcher_foreground.png'), optimize=True)
        save(Image.new('RGBA', (px, px), BLUE),
             os.path.join(folder, 'ic_launcher_background.png'), optimize=True)
        save(fitted(logo, round(48 * k)),
             os.path.join(folder, 'ic_launcher.png'), optimize=True)
    folder = os.path.join(RES, 'mipmap-anydpi-v26')
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, 'ic_launcher.xml'), 'w', newline='\n') as f:
        f.write(ADAPTIVE)


def tv_banner(logo):
    """Android TV's banner: the logo and the name, 320 x 180 px."""
    w, h = 320, 180
    top, bottom = (0x02, 0x5A, 0xE8), (0x01, 0x14, 0x6E)
    out = Image.new('RGBA', (w, h))
    for y in range(h):
        t = y / (h - 1)
        out.paste(tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)) + (255,),
                  (0, y, w, y + 1))
    mark = fitted(logo, 110)
    font = ImageFont.truetype(
        os.path.join(APP, 'assets', 'fonts', 'Vazirmatn-Bold.ttf'), 34)
    name = 'BlueGate VPN'
    draw = ImageDraw.Draw(out)
    left, top_, right, bottom_ = draw.textbbox((0, 0), name, font=font)
    gap = 14
    x = (w - (mark.width + gap + right - left)) // 2
    out.alpha_composite(mark, (x, (h - mark.height) // 2))
    draw.text((x + mark.width + gap - left, (h - (bottom_ - top_)) // 2 - top_),
              name, font=font, fill=(255, 255, 255, 255))
    save(out, os.path.join(RES, 'drawable-xhdpi', 'banner.png'), optimize=True)


def crisp(logo, size):
    image = fitted(logo, size)
    alpha = image.getchannel('A')
    rgb = image.convert('RGB').filter(
        ImageFilter.UnsharpMask(radius=0.6 if size <= 24 else 0.8,
                                percent=120, threshold=0))
    rgb = ImageEnhance.Color(ImageEnhance.Contrast(rgb).enhance(1.06)).enhance(1.10)
    out = rgb.convert('RGBA')
    out.putalpha(alpha)
    return out


def ico_bytes(logo, sizes):
    images = [crisp(logo, n) if n <= 48 else fitted(logo, n) for n in sizes]
    buf = io.BytesIO()
    images[-1].save(buf, format='ICO', sizes=[(n, n) for n in sizes],
                    append_images=images[:-1])
    return buf.getvalue()


def macos(logo):
    """The macOS icon: the logo in Apple's grid (824 in 1024, shadow)."""
    size, body = 1024, 824
    off = (size - body) // 2
    mask = Image.new('L', (body, body), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, body - 1, body - 1], radius=round(body * 0.225), fill=255)
    shadow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 90), (off, off + 12), mask)
    out = shadow.filter(ImageFilter.GaussianBlur(14))
    face = fitted(logo, body)
    out.paste(face, (off, off), mask)
    folder = os.path.join(APP, 'macos', 'Runner', 'Assets.xcassets',
                          'AppIcon.appiconset')
    for n in MACOS_SIZES:
        save(out.resize((n, n), Image.LANCZOS),
             os.path.join(folder, 'app_icon_%d.png' % n), optimize=True)


# Tray state colors: green connected, red error, blue system-proxy set.
DOT_GOOD, DOT_BAD, DOT_SET = (63, 225, 176), (226, 40, 80), (96, 165, 250)


def asleep(color):
    return tuple(round(c * 0.45 + g * 0.55) for c, g in zip(color, (150, 160, 158)))


def tray_icon(logo, dot=None, dot_alpha=255):
    """The logo (320 px) with a state dot at the bottom-right corner."""
    n = 320
    img = fitted(logo, n)
    if dot:
        d = ImageDraw.Draw(img)
        r = round(n * 0.13)
        cx, cy = n - r - round(n * 0.03), n - r - round(n * 0.03)
        d.ellipse([cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6],
                  fill=(255, 255, 255, 255))
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=dot + (dot_alpha,))
    return img.resize((80, 80), Image.LANCZOS)


def save_tray(big, folder, name, png_size):
    images = [big.resize((n, n), Image.LANCZOS) for n in TRAY_SIZES]
    buf = io.BytesIO()
    images[-1].save(buf, format='ICO', sizes=[(n, n) for n in TRAY_SIZES],
                    append_images=images[:-1])
    save_bytes(buf.getvalue(), os.path.join(folder, name + '.ico'))
    save(big.resize((png_size, png_size), Image.LANCZOS),
         os.path.join(folder, name + '.png'), optimize=True)


def tray(logo):
    app = os.path.join(APP, 'assets', 'tray')
    icons = {
        'off': tray_icon(logo),
        'on': tray_icon(logo, DOT_GOOD),
        'idle': tray_icon(logo, DOT_GOOD),
        'error': tray_icon(logo, DOT_BAD),
    }
    # Connecting: the dot fades in over four frames.
    for frame in range(1, 5):
        icons['busy%d' % frame] = tray_icon(
            logo, (255, 255, 255), dot_alpha=round(255 * frame / 4))
    for name, big in icons.items():
        save_tray(big, app, name, 64)
    folder = os.path.join(CORE, 'internal', 'desktop', 'tray')
    states = {
        'running': tray_icon(logo, DOT_GOOD),
        'set': tray_icon(logo, DOT_SET),
        'running-asleep': tray_icon(logo, asleep(DOT_GOOD)),
        'set-asleep': tray_icon(logo, asleep(DOT_SET)),
        'waiting': tray_icon(logo, (255, 255, 255), dot_alpha=160),
        'error': tray_icon(logo, DOT_BAD),
        'off': tray_icon(logo),
    }
    for name, big in states.items():
        save_tray(big, folder, name, 32)
        # The core embeds the base64 text and decodes at runtime, so a
        # plain `go build` (Docker, core-only) carries the new icons.
        for ext in ('ico', 'png'):
            src = os.path.join(MIRRORS, 'core', 'internal', 'desktop',
                               'tray', name + '.' + ext + '.b64')
            with open(src) as f:
                text = f.read()
            with open(os.path.join(folder, name + '.' + ext + '.b64'),
                      'w', newline='\n') as f:
                f.write(text)


def dart_logo(logo):
    """The in-app logo as embedded base64 (256 px), platform-proof."""
    buf = io.BytesIO()
    fitted(logo, 256).save(buf, format='PNG', optimize=True)
    encoded = base64.b64encode(buf.getvalue()).decode()
    lines = '\n'.join("  '%s'" % encoded[i:i + 76]
                      for i in range(0, len(encoded), 76))
    path = os.path.join(APP, 'lib', 'ui', 'logo_data.dart')
    with open(path, 'w', newline='\n') as f:
        f.write('''// The BlueGate logo (256 px PNG, base64), made by
// tool/app_icons.py from tool/logo.b64. Embedded so the app shows
// the current logo on every platform without a binary asset.
const blueGateLogoBase64 =
%s;
''' % lines)


def main():
    logo = load_logo()
    android(logo)
    tv_banner(logo)
    macos(logo)
    save_bytes(ico_bytes(logo, WINDOWS_SIZES),
               os.path.join(APP, 'windows', 'runner', 'resources', 'app_icon.ico'))
    save(fitted(logo, 256),
         os.path.join(APP, 'linux', 'runner', 'resources', 'app_icon.png'),
         optimize=True)
    save(fitted(logo, 256), os.path.join(APP, 'assets', 'logo.png'),
         optimize=True)
    desktop = os.path.join(CORE, 'internal', 'desktop')
    save_bytes(ico_bytes(logo, WINDOWS_SIZES),
               os.path.join(desktop, 'appicon.ico'))
    with open(os.path.join(MIRRORS, 'core', 'internal', 'desktop',
                           'appicon.ico.b64')) as f:
        text = f.read()
    with open(os.path.join(desktop, 'appicon.ico.b64'), 'w', newline='\n') as f:
        f.write(text)
    save(fitted(logo, 192),
         os.path.join(CORE, 'internal', 'service', 'web', 'icon.png'),
         optimize=True)
    with open(os.path.join(MIRRORS, 'core', 'internal', 'service', 'web',
                           'icon.png.b64')) as f:
        text = f.read()
    with open(os.path.join(CORE, 'internal', 'service', 'web', 'icon.png.b64'),
              'w', newline='\n') as f:
        f.write(text)
    save(fitted(logo, 256),
         os.path.join(ROOT, 'docs', 'images', 'logo.png'), optimize=True)
    tray(logo)
    dart_logo(logo)


if __name__ == '__main__':
    main()
