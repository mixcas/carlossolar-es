# carlossolar.es

Personal site of Carlos Solares — a Hugo static site deployed to GitHub Pages at
https://carlossolar.es/.

> **Status:** Builds cleanly on Hugo v0.167.0. Every push to `main` is built by GitHub Actions
> and published to `mixcas/mixcas.github.io`; `./deploy.sh` remains as a manual or offline
> fallback. The theme is committed in-repo, and the committed output is **reproducible** — a fresh
> `hugo` build matches `public/` byte-for-byte.

## Stack

| Layer | Technology |
|---|---|
| Static site generator | Hugo (Go), TOML config, no JS toolchain, no package manager |
| Theme | `nightgum` — vendored in-repo under `themes/nightgum/`, MIT, derived from the Jekyll theme *Heather* |
| Content | Markdown with TOML front matter; **currently zero content files** |
| Styling | One hand-written stylesheet + a self-hosted WOFF font (Linux Libertine) |
| Build output | `public/` — a git submodule pointing at `mixcas/mixcas.github.io` |
| Hosting | GitHub Pages (serves `mixcas.github.io`) |
| DNS / CDN | Cloudflare in front of GitHub Pages (`CNAME` file contains `carlossolar.es`) |
| Deploy | GitHub Actions on push to `main` (primary); `deploy.sh` for manual/offline runs (fallback) |

## Repository layout

```text
.
├── .github/
│   └── workflows/
│       └── deploy.yml  # build + publish to mixcas.github.io on push to main
├── .gitignore          # ignores .hugo_build.lock and resources/
├── .gitmodules         # submodule definition (public only)
├── archetypes/
│   └── default.md      # TOML front matter template used by `hugo new`
├── config.toml         # site config (baseurl, locale, title, theme, [params])
├── deploy.sh           # manual fallback: build + commit + push the public/ submodule
├── public/             # SUBMODULE → mixcas/mixcas.github.io (the published site)
└── themes/
    └── nightgum/       # the theme, tracked directly in this repo
```

There is **no `content/` directory** and **no root `layouts/`**; all templates resolve from
`themes/nightgum/`. `hugo new content …` refuses to run until a `content/` directory exists.

The theme is **not** a submodule: its files are committed here, so `git clone` alone is enough to
build (no `--recurse-submodules` needed). It was migrated off the removed `.Site.Author` /
deprecated `.Site.LanguageCode` APIs — see [Hugo version compatibility](#hugo-version-compatibility).

Theme files (`themes/nightgum/`):

| Path | Purpose |
|---|---|
| `layouts/index.html` | Home template: `head` + `description` partials, `<main class="home section">`, `{{ range site.RegularPages }}` |
| `layouts/404.html` | Not-found page |
| `layouts/_default/single.html` | Single page template |
| `layouts/_default/list.html` | List template for `section`, `taxonomy`, and `term` kinds (`tags/`, `categories/`, post sections) |
| `layouts/partials/head.html` | `<!doctype>`, `<head>` (lang, title, author + description meta), the `<header>`, and the `<h2>` subtitle rendered from `[params] description` through `safeHTML` |
| `layouts/partials/description.html` | Hand-written bio paragraphs (Ensenada / Mexico City, Videate, Github, public-CV link); no longer reads config |
| `layouts/partials/foot.html` | Closing `</footer></body></html>` |
| `layouts/shortcodes/gist.html` | `{{< gist >}}` shortcode |
| `layouts/shortcodes/youtube.html` | `{{< youtube >}}` shortcode |
| `static/style.css` | Site stylesheet (104 lines, Heather-derived) |
| `static/fonts/LinLibertine_DR.woff` | Self-hosted Linux Libertine font |
| `static/favicon.png`, `static/apple-touch-icon.png` | Icons |
| `theme.toml` | Theme metadata (`min_version = 0.13`, stale) |
| `README.md`, `archetypes/default.md` | Both **empty (0 bytes)** |

## How it works

```mermaid
graph LR
  A[push to main] --> B[GitHub Actions]
  B --> C[hugo → temp dir]
  C --> D[rsync into a clone of mixcas/mixcas.github.io]
  D --> E[commit + push main]
  E --> F[GitHub Pages]
  F --> G[Cloudflare]
  G --> H[carlossolar.es]
  M[./deploy.sh] -. manual fallback .-> C
```

- Pushing to `main` runs `.github/workflows/deploy.yml`: it builds into a temporary directory,
  rsyncs the output into a fresh clone of `mixcas/mixcas.github.io`, commits only if something
  changed, and pushes `main`. A failed build publishes nothing.
- Hugo writes the built site **directly into the `public/` submodule's working tree** when run
  without `--destination` (`publishDir` defaults to `public`), so a plain `hugo` or `hugo server`
  mutates a tracked submodule. Pass `--destination` (or `-d`) to build somewhere else;
  `deploy.sh` does this for you.
- `themes/nightgum` is now a normal directory in this repo: edit templates and stylesheets here,
  in place. No submodule pointer to bump.
- The output committed in `public/` now **matches** this repo's build output (verified by a
  clean `hugo -d` diff against `public/`), so rebuilding and deploying is lossless.

## Requirements

- **Hugo v0.158.0 or newer** (`site.Language.Locale` and the `locale` config key require it).
  Verified working with the current `brew` release, **v0.167.0**.
- Git, with SSH access to `mixcas/carlossolar-es` and `mixcas/mixcas.github.io` for manual
  deploys; the Actions deploy instead needs the `DEPLOY_TOKEN` repository secret (see
  [Deploy](#deploy)).
- Docker, if using the container route (optional).

## Getting started

```bash
git clone git@github.com:mixcas/carlossolar-es.git
cd carlossolar-es
git submodule update --init public    # only needed to build into/publish via public/
```

`git submodule update --init public` checks `public/` out **detached** at the recorded commit.
Before running `deploy.sh`, attach it to the branch: `git -C public switch main` (the script
refuses to deploy a detached checkout).

### Installing Hugo

`brew install hugo` installs the current release (0.167.0 as of writing), which builds this
theme cleanly:

```bash
brew install hugo
hugo version   # expect: hugo v0.167.0+extended ... darwin/arm64
```

Docker (any supported version, no local install):

```bash
docker run --rm -it -v "$PWD":/project -p 1313:1313 \
  ghcr.io/gohugoio/hugo:v0.167.0 server --bind 0.0.0.0
```

The image's working directory is `/project`, it runs as uid 1000, and `--bind 0.0.0.0` is what
makes the port reachable from the host.

On macOS, Docker Desktop only shares some host paths by default. Mounting an unshared directory
(e.g. under `/private/tmp`) succeeds but appears **empty** inside the container, and Hugo then
fails with `Unable to locate config file or config directory`. Keep the clone under `$HOME`.

## Develop

- `hugo server` → http://localhost:1313/ (defaults: port 1313, bind 127.0.0.1). Add
  `-D`/`--buildDrafts` to include drafts, `--disableFastRender` for exact rebuilds. Live reload
  works. A `content/` directory must exist first if new pages are to be authored.
- **`hugo`/`hugo server` write into `public/` by default** (see [Build](#build)), dirtying the
  submodule. For a preview that leaves `public/` alone, use
  `hugo server -d /tmp/hugo-preview` or the Docker command above (which also builds in place, so
  prefer `-d` there too if you care about the working tree).
- Editing the home page means editing `themes/nightgum/layouts/index.html` (markup),
  `themes/nightgum/layouts/partials/head.html` (the `<h2>` subtitle, from
  `config.toml` `[params] description`), or `themes/nightgum/layouts/partials/description.html`
  (the bio paragraphs, which are hard-coded there).

## Log content and Pages CMS authoring

Log posts live in `content/log/` as flat Markdown files with YAML front matter, for example
`content/log/on-keeping-a-log.md` → `/log/on-keeping-a-log/`. The file name is the URL slug.
`content/log/_index.md` is the section index (title and feed title only); it is not a post and
is excluded from the CMS.

Authoring happens in the hosted [Pages CMS](https://app.pagescms.org) editor, configured by
[`.pages.yml`](.pages.yml):

- **Collection:** *Log* — lists drafts and published posts; the section index is hidden.
- **Fields:** `title` (required), `date` (required, stored as `YYYY-MM-DD`), `description`
  (required), `lang` (`en` or `es`, defaults to `en`), `cover` (optional image), `draft`
  (defaults to `true`), `body` (rich text; Hugo shortcodes are preserved).
- **File names:** new posts are named from the title slug (`{primary}.md`), so renaming a
  title never changes a URL.
- **Media:** uploads go to `static/images/` and are saved as `/images/<name>`, URL-safe and
  limited to `jpg`, `jpeg`, `png`, `webp`, `avif` up to 5 MB. The `cover` field and images
  inserted in the body use the same library.

Publishing is an explicit step: turn `draft` off and save. The site owner must sign in to
Pages CMS with GitHub and install its GitHub App on `mixcas/carlossolar-es` before the hosted
UI is available.

## Build

```bash
hugo            # writes to ./public (Hugo's default publishDir)
hugo --minify   # optional
hugo -d /tmp/out   # build elsewhere, leaving public/ untouched
```

There are **no `content/` files**, so the build reports `Pages 8` and emits: the home page,
`404.html`, `sitemap.xml`, `index.xml` (RSS), and empty `tags/index.html` +
`categories/index.html` taxonomy list pages (each also gets an `index.xml`), plus a copy of
`themes/nightgum/static/*` (`style.css`, `favicon.png`, `apple-touch-icon.png`,
`fonts/LinLibertine_DR.woff`). The build is clean — no warnings or deprecations.

With content added, `_default/list.html` and `_default/single.html` render sections, taxonomy
terms, and individual posts.

`.hugo_build.lock` is created in the project root during builds and is git-ignored; it is safe to
delete.

## Deploy

Deployment is automatic. Every push to `main` triggers
[`.github/workflows/deploy.yml`](.github/workflows/deploy.yml), which:

1. installs **Hugo 0.167.0** (pinned in the workflow) and builds the site into a temporary
   directory;
2. clones `mixcas/mixcas.github.io` and mirrors the build into it with `rsync --delete`,
   keeping the hosting repo's `.git`, `.gitignore`, and `CNAME`;
3. commits only when the output changed, then pushes `HEAD:main`.

A failed build exits before step 2, so nothing is published. Only one deploy runs at a time
(`concurrency: group: deploy`), and queued runs wait rather than cancelling each other. Start a
run manually from the Actions tab (`workflow_dispatch`).

The workflow authenticates with the `DEPLOY_TOKEN` repository secret, a fine-grained personal
access token with **Contents: write** on `mixcas/mixcas.github.io`. The source repo itself is only
read (`permissions: contents: read`). If the secret is missing, the deploy job fails without
publishing. Creating the secret is a one-time repository-owner step.

### Manual fallback

`deploy.sh` performs the same build and publish locally, for offline work or when Actions is
unavailable:

```bash
git -C public switch main   # fresh clones leave public/ detached
./deploy.sh                 # commit message: "rebuilding site <date>"
./deploy.sh "my message"    # custom commit message
```

It fails fast (`set -euo pipefail`), refuses to run from a detached `public/`, builds into a
clean temporary directory with `--cleanDestinationDir`, mirrors the result into `public/` with
`rsync --delete` (keeping `.git`, `.gitignore`, and `CNAME`), exits successfully without
committing when the output is unchanged, and otherwise commits and pushes `HEAD:main`.

The parent repo is pushed separately (`git push origin main`) — `deploy.sh` only touches the
`public` submodule.

## Known issues & gotchas

1. **`public/` is checked out detached on fresh clones.** `git submodule update --init public`
   leaves a detached HEAD. `deploy.sh` now checks for this and exits with an error instead of
   silently pushing nothing. Fix: `git -C public switch main` before deploying.
2. **Actions deploys need the `DEPLOY_TOKEN` secret.** A fine-grained PAT with Contents: write on
   `mixcas/mixcas.github.io` must be stored as the `DEPLOY_TOKEN` Actions secret. Until the owner
   creates it, the deploy job fails without publishing anything.
3. **A plain `hugo` still writes into `public/`.** Only CI and `deploy.sh` build into a temporary
   directory; running `hugo` by hand dirties the submodule. Use `hugo -d <tmpdir>` for local
   builds.
4. **`baseurl` uses `http://` and is lowercase.** Lowercase is fine (Hugo lowercases config keys
   internally) but is non-idiomatic; `baseURL` with `https://` is correct for a
   Cloudflare-fronted HTTPS site. The emitted `sitemap.xml`, `index.xml`, and `<loc>` values
   currently advertise `http://carlossolar.es/`.
5. **`archetypes/default.md` has no `title`/`date`.** `hugo new content` output would need both
   filled in manually.
6. **No `content/` directory exists**, so `hugo new content post.md` fails with
   `no existing content directory configured for this project` until `content/` is created.
7. **`config.toml` `[params] description` is a single string used twice.** In `head.html` it
   becomes both the `<meta name="description">` and the visible `<h2>` subtitle, escaped in the
   former and `safeHTML` in the latter. Multi-line HTML there would break the meta tag.

## Hugo version compatibility

The theme was migrated for Hugo v0.158.0+; minimum supported version is **v0.158.0** (verified —
v0.156.0 fails because `site.Language.Locale` does not exist yet).

| API / key | Before | Now (in this repo) | Why |
|---|---|---|---|
| `.Site.Author` | `head.html:6` | `site.Params.author.name` | Removed in Hugo v0.156.0 (hard build error) |
| `.Site.LanguageCode` | `head.html:2` | `site.Language.Locale` | Deprecated v0.158.0, removed later |
| `languageCode` (config) | `config.toml:2` | `locale` | Deprecated v0.158.0 |
| `.Data.Pages` | `index.html:5` | `site.RegularPages` | Legacy API; also lists only regular pages, not section/taxonomy nodes |
| date layout | `index.html`, `single.html` | `2006-01-02` / `Jan 02, 2006` | The old `01`/`30` tokens are Go's *month*, producing crooked dates |
| taxonomy layouts | *(none)* | `_default/list.html` | Without it, `tags/` and `categories/` render nothing and Hugo warns `found no layout file … for kind "taxonomy"` |

`params.author.name` is read from `config.toml`:

```toml
[params]
  author.name = "Carlos Solares"
```

Because the templates are committed in this repo, upgrading Hugo only requires editing
`themes/nightgum/layouts/*` here — no submodule bump, no separate theme repo.

## License

- Theme `nightgum`: MIT (`themes/nightgum/LICENSE.md`), derived from the Jekyll theme *Heather*.
- No root `LICENSE` file exists; the site content and config are personal and unlicensed.
