# Installing BlueGate VPN on Windows

Persian version: [install-windows_fa.md](install-windows_fa.md).

## Download

Download from the project's GitHub releases page:
<https://github.com/paliparsa/BlueGate-vpn-client/releases/latest>

For Windows there are two files:

- **`BlueGate-VPN-Windows-Setup-x64.exe`** — the normal installer.
  Take this one if you are not sure.
- **`BlueGate-VPN-Windows-x64.zip`** — the portable version; no
  install, it runs from any folder after unzipping.

Only download BlueGate VPN from that releases page (or the Telegram
channel [t.me/blluegate](https://t.me/blluegate) linking to it).
Copies from other sites may be modified.

## "Windows protected your PC" (SmartScreen)

Windows shows this blue warning for new installers it does not know
yet. It does not by itself mean the file is harmful. If you
downloaded the file from the releases page above:

1. Click **More info**.
2. Click **Run anyway**.

If **Run anyway** is not offered, check that the file name is exactly
`BlueGate-VPN-Windows-Setup-x64.exe` and that you got it from the
official releases page before doing anything else.

## Antivirus warnings

VPN apps install a network driver/service and route traffic, which
some antivirus products flag heuristically, especially for new
releases. If your antivirus quarantines the installer or a file
inside the portable zip:

1. First verify the download (next section). If the checksum does
   not match, delete the file and download it again — do not run it.
2. If the checksum matches, restore the file from quarantine and add
   an exception for the BlueGate VPN folder in your antivirus.

## Verify the download (SHA-256)

Each release includes **`SHA256SUMS.txt`** with the SHA-256 checksum
of every file. To check your download, open PowerShell in the folder
with the downloaded file and run:

```powershell
Get-FileHash .\BlueGate-VPN-Windows-Setup-x64.exe -Algorithm SHA256
```

Compare the printed hash with the line for that file in
`SHA256SUMS.txt` from the same release. They must match exactly.

## Updating

Install the new version over the existing app without uninstalling
it first, so your login and settings are kept. The portable version
can be unzipped over the old folder the same way.

## Uninstalling

Uninstall from **Settings → Apps → Installed apps → BlueGate VPN**,
like any other Windows program. Uninstalling removes the app and its
service; if you want to keep your accounts and settings for a later
reinstall, export a backup from inside the app first.
