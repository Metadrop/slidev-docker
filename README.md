# slidev-docker

A Docker image to develop, export and publish [Slidev](https://sli.dev)
presentations without installing Node or a browser on your machine.

```text
ghcr.io/metadrop/slidev-docker:<version>
```

It contains the tools only. Your presentations and their dependencies stay in
your project and are mounted or checked out at run time.

## What is inside

| Piece | Version | Notes |
|---|---|---|
| Node | 24.21.0 (Debian bookworm, slim) | Base image pinned by digest |
| pnpm | 12.16.1 | |
| Chromium headless shell | from Playwright 1.65.1 | With its system libraries, for `slidev export` |
| `chromium-nohint` | | Chromium with `--font-render-hinting=none`, so text in PDFs wraps as on screen |
| `slides-decks` | | Lists the decks of a project: `slides.md` and `slides-*.md` at its root |
| `slides-build-site` | | Builds every deck as a web presentation with its PDF, plus an index page, into `_site/` |

Slidev itself is not in the image: each project installs it from its own
lockfile, so every project chooses its Slidev version and theme.

## Project requirements

- Slidev installed with pnpm: `package.json` and `pnpm-lock.yaml` with
  `@slidev/cli`.
- For PDF export, `playwright-chromium` at the same version as the image's
  Playwright (1.65.1), or Playwright looks for a browser that is not installed.
  Its install script is not needed: the browser is already in the image.
- Decks at the project root named `slides.md` or `slides-*.md`
  (`slides-talk.md`, `slides-social.md`…). Other Markdown files, such as a
  README or notes, are not treated as decks. Decks with other names or in
  subfolders can be added with `EXTRA_DECKS`, by name or with a pattern such
  as `content/*/slides.md`.

## Local use with Docker Compose

`compose.yml` in your project:

```yaml
services:
  slidev:
    image: ghcr.io/metadrop/slidev-docker:1.3.0
    # Your user, so files created in the container are yours (`id -u`, `id -g`)
    user: "1000:1000"
    working_dir: /app
    volumes:
      - ./:/app
    ports:
      - "127.0.0.1:3030:3030"
    shm_size: 256m   # Chromium needs more shared memory than Docker's default
    # Slidev only honours --bind together with --remote
    command: pnpm exec slidev slides.md --remote --bind 0.0.0.0 --port 3030
```

Then:

```sh
docker compose run --rm slidev pnpm install --frozen-lockfile
docker compose up                          # http://localhost:3030
docker compose run --rm slidev pnpm exec slidev export slides.md \
  --output slides.pdf --executable-path /usr/local/bin/chromium-nohint
docker compose run --rm slidev slides-build-site     # _site/
```

## GitLab Pages

`.gitlab-ci.yml`, publishing every deck from the default branch and a
browsable preview on merge requests:

```yaml
.slides:
  image: ghcr.io/metadrop/slidev-docker:1.3.0
  before_script:
    - pnpm install --frozen-lockfile

pages:
  extends: .slides
  script:
    - slides-build-site
    # Pages publishes public/. Slidev's own public/ folder, if any, is already
    # copied into every deck, so the site can take its place.
    - rm -rf public && mv _site public
  artifacts:
    paths:
      - public
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH

slides:preview:
  extends: .slides
  variables:
    SITE_PREVIEW: "1"
  script:
    - slides-build-site
  artifacts:
    expose_as: "Slides preview"
    paths:
      - _site/
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
```

The base path comes from `CI_PAGES_URL`, so it works with and without a unique
Pages domain.

## `slides-build-site` options

| Variable | Effect |
|---|---|
| `EXTRA_DECKS` | More decks to build, separated by spaces: file names or shell patterns, e.g. `proposal.md docs/talk.md content/*/slides.md`. A pattern that matches nothing fails the build |
| `SITE_DIR` | Output folder (default `_site`) |
| `SITE_BASE_PATH` | URL path the site is served from, without a trailing slash; empty for the root of a domain. Defaults to the path of `CI_PAGES_URL` |
| `SITE_TITLE` | Title of the index page (default: `CI_PROJECT_TITLE`, or "Slides") |
| `SITE_PREVIEW=1` | Relative paths and no PDFs, to browse the site from any URL, such as a CI artifact |

Each deck is published in a folder named after its path: `slides-social.md`
→ `slides-social/`, `docs/talk.md` → `docs-talk/`. A deck called `slides.md`
inside a folder takes the folder's name: `content/2026-intro/slides.md` →
`2026-intro/`. If two decks would get the same folder, the build stops before
building anything.

Decks are built with hash routing (`…/deck/#/3`), so reloading any slide works
on any static host. Speaker notes are never published.

## Releasing

1. Change `Dockerfile`, `setup.sh` or `bin/`.
2. Open a pull request: the workflow builds the image and checks its tools.
3. After merging, tag the release: `git tag v1.1.0 && git push origin v1.1.0`.
   The workflow publishes `:1.1.0` and `:1.1`.

Only version tags publish; tags are never moved. Pin an exact version, ideally
with its digest (`:1.0.0@sha256:…`).

## Security

- The build reads only `Dockerfile`, `setup.sh` and `bin/` (see
  `.dockerignore`) and downloads public packages: no secrets at build time.
- The workflow's actions are pinned to commits, and only version tags can
  publish.
- Every version in `setup.sh` was published at least 15 days before it was
  added.
