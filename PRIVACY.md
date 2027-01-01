# Privacy Policy — BlueGate VPN

_Last updated: 2027-01-01 · Applies to the BlueGate VPN app (Android,
Windows, macOS, Linux). Persian version:
[docs/readme/PRIVACY_fa.md](docs/readme/PRIVACY_fa.md)._

BlueGate VPN is an independent, unofficial, open-source (GPL-3.0) app.
It is not made, owned, sponsored, or endorsed by Mozilla, Psiphon Inc.,
or Cloudflare, and is not affiliated with them. The app contains no
advertising and no analytics or crash-reporting SDKs; the source code
is public, so every claim below can be checked against it.

BlueGate VPN has three engines. What happens to your traffic depends
on which one you use.

## Mozilla mode

You sign in with your own Firefox Account. Your password and sign-in
tokens stay on your device; sign-in, account, server-list, and
Guardian (quota/connection) requests go to Mozilla's services, and
your VPN traffic is carried through Mozilla's servers on Fastly's
infrastructure. Mozilla and Fastly therefore see your connection the
way any VPN provider does, and their own privacy policies and terms
apply to that traffic and to your account. We do not operate those
servers and cannot make promises about their logging.

## BlueGate mode

With your own profiles and subscriptions (VLESS/VMess/Trojan/
Shadowsocks), traffic goes to the servers in those profiles, which
you chose; their operators' policies apply.

With a BlueGate license, the app talks to the BlueGateShop API at
`https://bluegate.roshava.app` to activate and check the license: it
sends the license code, a device token, your platform, and the app
version, so the shop can validate the code, enforce the device limit,
and return your configs. License configs are stored encrypted on
your device and cannot be copied out of the app; the app never sees
the subscription URL behind them. The shop is a separate service with
its own account and payment data; this policy covers only the app.

## Psiphon / WARP mode

This mode needs an active BlueGate license with Psiphon access
enabled (license checks work as above). Traffic is carried by the
Psiphon network and/or Cloudflare WARP, depending on the route you
pick; those operators see your connection as their policies describe.
We do not operate the Psiphon or WARP networks.

## Relays (only for Mozilla API requests, never for VPN traffic)

- **Personal relay:** if you set one (Settings → Relay server), the
  app may send Mozilla sign-in, account, server-list, and Guardian
  requests through a relay **you** run (for example your own
  Cloudflare Worker or PHP file) when Mozilla cannot be reached
  directly. Whoever runs that relay can see those requests, so use
  only a relay you run yourself. VPN traffic never goes through it.
- **Shared relay recovery:** with the Shared relay switch on (the
  default) and no personal relay enabled, if a Guardian request is
  refused with HTTP 451 (region unavailable) and a direct retry does
  not recover it, the app reads a list of shared relay addresses from
  the public manifest repository
  (`paliparsa/update-manifests` on GitHub, with a jsDelivr mirror)
  and may retry that Guardian request through one of them. Only
  Guardian API requests are carried this way — not login, not server
  lists, and never VPN tunnel traffic. You can turn this off with
  the Shared relay switch.

## Lists the app downloads

To route traffic correctly the app periodically downloads public
routing data over HTTPS: the per-region list of Android apps that
connect directly (`paliparsa/bluegate-direct-apps`), geo site/IP
rule files (the Iran-v2ray-rules project), and country flag images
(flag-icons) — from GitHub and the jsDelivr CDN. These downloads
reveal to GitHub/jsDelivr only that an IP address fetched a public
file, like any web request; no account or license data is sent.

## What is stored on your device

Your accounts, settings, profiles, and license state are stored
locally on your device. The backup feature exports your accounts and
settings into one file **you** choose where to put; treat that file
as a secret, because whoever has it can restore your accounts. The
app does not upload your backup anywhere.

## DNS

The app supports encrypted DNS (DNS over HTTPS). If you configure an
encrypted-DNS provider, that provider sees the names you look up, as
with any DNS resolver.

## Contact

Questions about this policy or the app: the Telegram channel
[t.me/blluegate](https://t.me/blluegate), or this repository.
Questions about your Firefox Account belong to Mozilla; questions
about a purchase or license belong to the BlueGate shop.
