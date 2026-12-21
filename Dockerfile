# Headless BlueGate VPN: the Linux core (SOCKS5 and HTTP proxy, and the web
# panel), with the WARP engine and its Psiphon helper beside it
# (/usr/local/bin/aether, /usr/local/bin/pt/psiphon-tunnel-core, LICENSES and
# capability.json under /usr/local/share/bluegate-vpn/aether/). The engine
# files come from third_party/aether/linux-<arch>/, which CI extracts
# allowlist-only with pinned checksums (.github/actions/warp-engine); a
# local build must put them there too, or pass ALLOW_NO_WARP=1 to build a
# core-only image on purpose. The version baked into the binary is
# app/pubspec.yaml, the same "major.minor.patch" a release tag vX.Y.Z must
# name.

ARG GO_VERSION=1.27.2
# build compiles the core from these sources. prebuilt takes a core built
# outside, from docker-prebuilt/linux-<arch>/bluegate-vpn-core: the release
# workflow does that when it builds with its optional build profile, the
# same core the Linux release packages carry.
ARG CORE=build

FROM --platform=$BUILDPLATFORM golang:${GO_VERSION}-bookworm AS build

ARG GO_VERSION
ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT
ARG VERSION=

WORKDIR /src
COPY core/go.mod core/go.sum core/
WORKDIR /src/core
RUN set -eu \
    && goversion="$(awk '/^go / { print $2; exit }' go.mod)" \
    && if [ "$goversion" != "$GO_VERSION" ]; then \
         echo "Dockerfile GO_VERSION is ${GO_VERSION} but core/go.mod says ${goversion}" >&2; \
         exit 1; \
       fi \
    && go mod download

COPY core/ /src/core/
COPY app/pubspec.yaml /src/app/pubspec.yaml

RUN set -eu \
    && version="$VERSION" \
    && if [ -z "$version" ]; then \
         version="$(sed -n 's/^version:[[:space:]]*\([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p' /src/app/pubspec.yaml)"; \
       fi \
    && test -n "$version" \
    && goarch="${TARGETARCH:-$(go env GOARCH)}" \
    && goarm="" \
    && if [ "$goarch" = "arm" ]; then \
         case "$TARGETVARIANT" in \
           v6) goarm=6 ;; \
           *) goarm=7 ;; \
         esac; \
       fi \
    && export CGO_ENABLED=0 GOOS="${TARGETOS:-linux}" GOARCH="$goarch" \
    && if [ -n "$goarm" ]; then export GOARM="$goarm"; fi \
    && flags="-s -w -X github.com/paliparsa/BlueGate-vpn-client/core/internal/version.Current=${version}" \
    && go build -trimpath -tags bluegate_server -ldflags "$flags" -o /out/bluegate-vpn-core ./cmd/bluegate-vpn-core

FROM scratch AS prebuilt
ARG TARGETARCH
COPY docker-prebuilt/linux-${TARGETARCH}/bluegate-vpn-core /out/bluegate-vpn-core

FROM ${CORE} AS core

FROM debian:bookworm-20261123-slim

ARG VERSION=
ARG SOURCE=https://github.com/paliparsa/BlueGate-vpn-client
ARG TARGETARCH
ARG ALLOW_NO_WARP=0

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/lib/bluegate-vpn

COPY --from=core /out/bluegate-vpn-core /usr/local/bin/bluegate-vpn-core
COPY docker/entrypoint.sh /usr/local/bin/docker-entrypoint
COPY LICENSE /usr/local/share/bluegate-vpn/LICENSE
# The whole staging folder (its README is tracked, so this COPY works in a
# plain checkout); the RUN below picks this architecture and fails closed
# when the engine/helper are absent, unless ALLOW_NO_WARP=1.
COPY third_party/aether/ /tmp/aether-staging/
RUN set -eu \
    && chmod 755 /usr/local/bin/bluegate-vpn-core /usr/local/bin/docker-entrypoint \
    && stage="/tmp/aether-staging/linux-${TARGETARCH}" \
    && if [ -f "$stage/aether" ] && [ -f "$stage/pt/psiphon-tunnel-core" ] \
         && [ -f "$stage/capability.json" ] && [ -d "$stage/LICENSES" ]; then \
         install -m 0755 "$stage/aether" /usr/local/bin/aether; \
         install -D -m 0755 "$stage/pt/psiphon-tunnel-core" /usr/local/bin/pt/psiphon-tunnel-core; \
         install -D -m 0644 "$stage/capability.json" /usr/local/share/bluegate-vpn/aether/capability.json; \
         mkdir -p /usr/local/share/bluegate-vpn/aether; \
         cp -r "$stage/LICENSES" /usr/local/share/bluegate-vpn/aether/LICENSES; \
       elif [ "$ALLOW_NO_WARP" = "1" ]; then \
         echo "No WARP engine/helper for linux-${TARGETARCH}; core-only image because ALLOW_NO_WARP=1" >&2; \
       else \
         echo "No complete WARP engine/helper under third_party/aether/linux-${TARGETARCH} (need aether, pt/psiphon-tunnel-core, capability.json, LICENSES/); refusing a silently degraded image (pass ALLOW_NO_WARP=1 to opt out)" >&2; \
         exit 1; \
       fi \
    && rm -rf /tmp/aether-staging

VOLUME ["/var/lib/bluegate-vpn"]
EXPOSE 10820/tcp 10810/tcp 10810/udp

LABEL org.opencontainers.image.title="BlueGate VPN" \
      org.opencontainers.image.description="Headless BlueGate VPN core: a SOCKS5 and HTTP proxy and the web panel" \
      org.opencontainers.image.licenses="GPL-3.0-only" \
      org.opencontainers.image.source="${SOURCE}" \
      org.opencontainers.image.version="${VERSION:-unknown}" \
      org.opencontainers.image.documentation="${SOURCE}/blob/main/docs/DOCKER.md"

ENV TZ=UTC
ENTRYPOINT ["/usr/local/bin/docker-entrypoint"]
