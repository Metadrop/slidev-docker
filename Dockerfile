# Tools to preview, export and publish Slidev presentations: Node, pnpm,
# Chromium for PDF export, and the slides-decks and slides-build-site commands.
# Presentations and their dependencies come from each project at run time,
# never at build time.

# Node 24 LTS, image published on 2026-10-06, pinned by digest (immutable)
FROM node:24.21.0-bookworm-slim@sha256:d6aa754f16b3197301076f047b5def2f02ea1dbbc2ca920407d46d7ec7f87b20

# pnpm, and Chromium with its system libraries for PDF export (setup.sh)
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
COPY setup.sh /tmp/setup.sh
RUN sh /tmp/setup.sh && rm /tmp/setup.sh

# slides-decks and slides-build-site
COPY --chmod=0755 bin/ /usr/local/bin/

# No USER: CI jobs usually run as root on the checked-out project; locally,
# run the container as your own user (see the compose example in README.md).
WORKDIR /app
ENV PNPM_HOME=/home/node/.local/share/pnpm \
    CI=true
EXPOSE 3030
