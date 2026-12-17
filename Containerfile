# Caddy with the Cloudflare DNS provider module (caddy-dns/cloudflare), for ACME DNS-01 certificates.
#
# Build (multi-arch, no emulation needed: xcaddy always runs on the build host and cross-compiles):
#   podman build --platform linux/amd64,linux/arm64 --manifest localhost/caddy:latest .
# Pin other versions:
#   --build-arg CADDY_RELEASE=2.11.9 --build-arg CLOUDFLARE_PLUGIN_VERSION=0.2.4
#
# Versions are given WITHOUT a leading "v". The Caddy argument is not called CADDY_VERSION because the
# official -builder image sets an ENV of that name (with a leading "v"), which overrides a build argument.

ARG CADDY_RELEASE=2.11.9
ARG CLOUDFLARE_PLUGIN_VERSION=0.2.4

# ---- build: compile Caddy with the plugin ---------------------------------------------------------
FROM --platform=$BUILDPLATFORM docker.io/library/caddy:${CADDY_RELEASE}-builder AS build
ARG CADDY_RELEASE
ARG CLOUDFLARE_PLUGIN_VERSION
ARG TARGETOS
ARG TARGETARCH
RUN set -eu; \
    GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" xcaddy build "v${CADDY_RELEASE}" \
      --with "github.com/caddy-dns/cloudflare@v${CLOUDFLARE_PLUGIN_VERSION}" \
      --output /usr/bin/caddy; \
    # Apache-2.0 section 4(a): ship the licenses of the redistributed Caddy and plugin sources.
    mkdir -p /licenses/caddy /licenses/caddy-dns-cloudflare; \
    curl -fsSL --retry 3 -o /licenses/caddy/LICENSE \
      "https://raw.githubusercontent.com/caddyserver/caddy/v${CADDY_RELEASE}/LICENSE"; \
    curl -fsSL --retry 3 -o /licenses/caddy-dns-cloudflare/LICENSE \
      "https://raw.githubusercontent.com/caddy-dns/cloudflare/v${CLOUDFLARE_PLUGIN_VERSION}/LICENSE"

# ---- final: the official Caddy image with the custom binary ---------------------------------------
# Same layout as the official image: /etc/caddy/Caddyfile, state in /data and /config, ports 80/443/2019.
FROM docker.io/library/caddy:${CADDY_RELEASE}
COPY --from=build /usr/bin/caddy /usr/bin/caddy
COPY --from=build /licenses/ /usr/share/licenses/
