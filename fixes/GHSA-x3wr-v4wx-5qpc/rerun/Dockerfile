# Toolbox "node" (lane B3; packages/toolbox/manifest.json). The default toolbox of slot npm. Node (with corepack for the
# other package managers) + git, patch, CA certificates, and python3 + make + g++ for native add-ons (research 02 gap 8).
# BASE pinned by its multi-CPU index digest; a variant is the same file with another pinned BASE.
ARG BASE=node:24.22.2-bookworm-slim@sha256:01d566e8d94d8c619591d78652babfccd3c6992a3dffa9ed5ab39e11cf6c70e9
FROM ${BASE}
RUN apt-get update \
 && apt-get install -y --no-install-recommends git patch ca-certificates python3 make g++ \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -u 10001 -m -d /home/bpuser -s /bin/sh bpuser
ENV NPM_CONFIG_UPDATE_NOTIFIER=false NPM_CONFIG_FUND=false NPM_CONFIG_AUDIT=false COREPACK_ENABLE_DOWNLOAD_PROMPT=0
LABEL bp.toolbox.id="node" bp.toolbox.file="dockerfiles/node/Dockerfile"
WORKDIR /work
