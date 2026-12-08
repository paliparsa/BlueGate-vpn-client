"""Decodes the icon base64 mirrors (tool/icons/**.b64, made by
tool/app_icons.py) back to the binary icon files, in place.

Standard library only, so every build can run it: the Gradle, CMake,
and scripts/build-* hooks call it before packaging, because the
repository carries the icons as text. Safe to run repeatedly.
"""
import base64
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
                data = base64.b64decode(f.read(), validate=True)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(target, 'wb') as f:
                f.write(data)
            count += 1
    print('decoded %d icon files' % count)
    return 0 if count else 1


if __name__ == '__main__':
    sys.exit(main())
