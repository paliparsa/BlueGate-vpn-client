"""Decodes the icon base64 mirrors (tool/icons/**.b64, made by
tool/app_icons.py) back to the binary icon files, in place.

Standard library only, so every build can run it: the Gradle, CMake,
and scripts/build-* hooks call it before packaging, because the
repository carries the icons as text. Safe to run repeatedly.
"""
import base64
import binascii
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
MIRRORS = os.path.join(HERE, 'icons')


def main():
    count = 0
    for folder, _, names in os.walk(MIRRORS):
        for name in names:
            if not name.endswith('.b64'):
                continue
            mirror = os.path.join(folder, name)
            target = os.path.join(ROOT, os.path.relpath(mirror, MIRRORS)[:-4])
            with open(mirror) as f:
                # The mirrors are line-wrapped; whitespace is formatting,
                # not data. Strip only that, then validate strictly so a
                # genuinely corrupt mirror still fails the build.
                encoded = ''.join(f.read().split())
            try:
                data = base64.b64decode(encoded, validate=True)
            except binascii.Error as e:
                print('%s: invalid base64: %s' % (mirror, e), file=sys.stderr)
                return 1
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(target, 'wb') as f:
                f.write(data)
            count += 1
    print('decoded %d icon files' % count)
    return 0 if count else 1


if __name__ == '__main__':
    sys.exit(main())
