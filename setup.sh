#!/bin/sh
# Tools for building and exporting decks, installed as root by the Dockerfile.
# Every version is pinned and was published more than 15 days ago.
set -eu

PNPM_VERSION=12.16.1
# Must match playwright-chromium in the projects' package.json, or Playwright
# looks for a browser revision that is not installed.
PLAYWRIGHT_VERSION=1.65.1

: "${PLAYWRIGHT_BROWSERS_PATH:=/ms-playwright}"
export PLAYWRIGHT_BROWSERS_PATH

# pnpm, with no install scripts.
npm install -g --ignore-scripts "pnpm@${PNPM_VERSION}"

# PDF export: Chromium headless shell and its system libraries.
npm install -g --ignore-scripts "playwright@${PLAYWRIGHT_VERSION}"
playwright install --with-deps --only-shell chromium
npm uninstall -g playwright
npm cache clean --force
rm -rf /var/lib/apt/lists/*

# `slidev export` cannot pass Chromium flags, only --executable-path. This
# wrapper adds --font-render-hinting=none: without it Chromium snaps glyph
# widths to whole pixels, so PDF text is wider than on screen and wraps
# differently (fix from metadrop-web-audit-report).
bin="$(find "$PLAYWRIGHT_BROWSERS_PATH" -type f -name chrome-headless-shell | head -1)"
test -x "$bin"
printf '#!/bin/sh\nexec "%s" --font-render-hinting=none "$@"\n' "$bin" > /usr/local/bin/chromium-nohint
chmod +x /usr/local/bin/chromium-nohint
