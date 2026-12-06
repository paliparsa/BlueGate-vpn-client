# Xray's QUIC stack pulls in wlynxg/anet, which uses //go:linkname into
# net.zoneCache; Go 1.23+ rejects that at link time unless the check is
# disabled. The Android gomobile build sources this file for local_ldflags.
local_ldflags=' -checklinkname=0'
