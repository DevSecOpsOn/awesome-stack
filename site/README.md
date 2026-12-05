# Site

Static landing page and stack catalog published to GitHub Pages at
<https://devsecopson.github.io/awesome-stack/>.

The visual source is the Stitch design under `.stitch/designs/` (local only,
git-ignored). This directory contains the production version: hand-written
HTML, compiled Tailwind CSS and inline SVG icons, with no CDN JavaScript.

## Build

```sh
cd site
npm ci
npm run build
```

`npm run build` compiles `input.css` into `dist/assets/app.css` and then
`build.mjs` copies the static files into `dist/`. The artifact contains:

```text
dist/
├── .nojekyll
├── 404.html
├── assets/app.css
├── assets/icon.svg
├── index.html
├── robots.txt
├── site.webmanifest
└── sitemap.xml
```

Preview it locally:

```sh
python3 -m http.server -d dist 8123
# http://127.0.0.1:8123/
```

## Deploy

`.github/workflows/pages.yml` builds this directory on every push to `main`
that touches `site/**` and deploys the artifact with the official Pages
actions. One-time repository setup: **Settings → Pages → Build and
deployment → Source → GitHub Actions**.

The workflow fails if `dist/index.html` or `dist/assets/app.css` is missing, if
`.nojekyll` is absent, or if the artifact still references
`cdn.tailwindcss.com`.

## Editing

- Copy lives directly in `index.html`; Tailwind classes are compiled from the
  files listed in `tailwind.config.js`.
- Add new utility classes to `input.css` only when they are shared patterns
  (the grid background, icon defaults, skip link).
- Icons are `<symbol>` definitions in the inline sprite at the top of
  `index.html`. Reference them with `<svg class="icon"><use href="#i-name" /></svg>`.
- Keep the repository URL pointed at `DevSecOpsOn/awesome-stack`; the catalog
  links resolved to per-stack directories on `main`.
