# Security operations

## Psiphon bootstrap

BlueGate currently uses public Aether/PattNG bootstrap values. They are
**not dedicated and not presented as authorized Psiphon sponsor values**.
The values stay hidden/non-copyable and license-gated, the engine archive
is checksum-pinned, and catalog delivery is signed/time-bound. Residual
risk: the public bootstrap may be rate-limited, blocked, or withdrawn;
obtaining dedicated PropagationChannelId/SponsorId/server-list/signing
values from Psiphon remains the durable fix.

## Release and secret rotation

- Never rotate signing, Android keystore, profile, Cloudflare, GitHub, or
  VPS credentials in chat/logs. Record owner/location/date/result only.
- Android keystore or desktop signing-key compromise requires a new key,
  a new release, and an explicit user migration notice; old signatures
  must not be trusted for new updates.
- Publish the desktop signing **public** key in the repository/installer
  before claiming installer signature verification. Until then the
  installer verifies SHA-256 and the signed checksum file's presence and
  version, but checksum and signature come from the same release source.
- Relay manifests are HTTPS and size-bounded but not yet signed. Treat
  the manifest repository as a credential-bearing trust boundary; a
  signed manifest with expiry/rollback protection remains required for
  full closure.
- Rotate one credential at a time, verify the affected platform/flow,
  then revoke the old value. Keep offline backups of signing material.
