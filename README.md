# slidev-docker

Docker image with everything needed to preview, export and publish
[Slidev](https://sli.dev) decks that follow the Metadrop slides standard:
Node 24, pnpm and Chromium (for PDF export), plus two commands for the GitLab
Pages build.

```text
ghcr.io/metadrop/slidev-docker:<version>
```

The image is public. It holds only public software and generic scripts; the
decks and the Metadrop theme come from each project at run time and are never
part of it.

## What is inside

| Piece | Version | Notes |
|---|---|---|
| Node | 24.21.0 (Debian bookworm, slim) | Pinned by digest |
| pnpm | 12.16.1 | Installed without install scripts |
| Chromium headless shell | from Playwright 1.65.1 | With its system libraries, for `slidev export` |
| `chromium-nohint` | | Chromium with `--font-render-hinting=none`, so PDF text wraps as on screen |
| `slides-decks` | | Lists the decks: every `*.md` at the project root except README, AGENTS, CLAUDE and CHANGELOG |
| `slides-build-site` | | Builds every deck (web presentation + PDF) and an index page into `_site/` |

Slidev itself is not in the image: each project installs it from its own
lockfile (`pnpm install --frozen-lockfile`), with the theme as a submodule.

**Keep in sync:** `PLAYWRIGHT_VERSION` in `setup.sh` must equal the
`playwright-chromium` version in the projects' `package.json`, or Playwright
looks for a browser that is not in the image.

## Usage

In a project's `compose.yaml`:

```yaml
services:
  slidev:
    image: ghcr.io/metadrop/slidev-docker:1.0.0@sha256:<digest>
```

In GitLab CI, through the `slidev.gitlab-ci.yaml` template of
`metadrop-group/gitlabci-templates`, which runs `slides-build-site` and
publishes the result on GitLab Pages.

`slides-build-site` options (environment variables):

| Variable | Effect |
|---|---|
| `EXTRA_DECKS` | More decks to build, e.g. `theme/example.md` |
| `SITE_DIR` | Output folder (default `_site`) |
| `SITE_BASE_PATH` | URL path the site is served from; in CI it comes from `CI_PAGES_URL` |
| `SITE_TITLE` | Title of the index page (default: the GitLab project title) |
| `SITE_PREVIEW=1` | Preview for the merge request artifact browser: relative paths, no PDFs |

## Releasing

1. Change `Dockerfile`, `setup.sh` or `bin/`. Every version must have been
   published more than 15 days ago.
2. Open a pull request: the workflow builds the image and checks the tools.
3. After merging, tag the release: `git tag v1.1.0 && git push origin v1.1.0`.
   The workflow publishes `:1.1.0` and `:1.1`.
4. Update the projects: the image tag and digest in `compose.yaml` and in the
   CI template's `image` input.

Tags are never moved or reused. Only version tags publish; branches and pull
requests only build.

## Security

- No secrets at build time: the build reads only `Dockerfile`, `setup.sh` and
  `bin/` (see `.dockerignore`) and downloads public packages.
- The workflow's actions are pinned to commits, and its token can write
  packages only on version tags.
- Projects pin the image by digest, so a changed image never runs unnoticed.
