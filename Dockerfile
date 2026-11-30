# Metadrop slides image: the tools to preview, export and publish Slidev decks
# that follow the Metadrop slides standard (metadrop-slidedev on GitLab).
# Public: it holds only public software and generic scripts. Decks and the
# theme come from each project at run time, never at build time.

# Node 24 LTS, image published on 2026-10-06, pinned by digest (immutable)
FROM node:24.21.0-bookworm-slim@sha256:d6aa754f16b3197301076f047b5def2f02ea1dbbc2ca920407d46d7ec7f87b20

# pnpm, and Chromium with its system libraries for PDF export (setup.sh)
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
COPY setup.sh /tmp/setup.sh
RUN sh /tmp/setup.sh && rm /tmp/setup.sh

# slides-decks and slides-build-site
COPY --chmod=0755 bin/ /usr/local/bin/

# No USER: CI jobs run as root on the checked-out project; locally the
# project's compose.yaml runs the container as the host user.
WORKDIR /app
ENV PNPM_HOME=/home/node/.local/share/pnpm \
    CI=true
EXPOSE 3030
