# docs/ — the Manvel 4X website

This folder is the project site, published by GitHub Pages at
<https://smokewaterdev.github.io/FS25_Manvel_4X/>. It is **not** part of the
mod: `tools/build_release.py` excludes `docs/` from the release zip.

## How it's built

- Plain Markdown pages, rendered by GitHub Pages' built-in Jekyll with the
  [Just the Docs](https://just-the-docs.com/) theme (pulled in as a remote
  theme in `_config.yml`, so there is nothing to install for a normal edit).
- Pages setting: **Settings → Pages → Deploy from a branch → `main` / `/docs`**.
  The site rebuilds a minute or two after anything under `docs/` lands on
  `main`, so site changes ship with the release PR like everything else.
- Navigation comes from each page's front matter (`title`, `parent`,
  `nav_order`). Section landing pages carry `has_children: true`.

## Images

Put images in `assets/images/` as `.jpg` or `.webp` where you can.
`.gitattributes` keeps everything under `docs/` out of Git LFS. That matters:
Pages doesn't fetch LFS objects, so an LFS-tracked image would be published
as a pointer file and show up broken.

The current images were made from the shipped assets:

- `preview.jpg` — `preview.dds`, resized to 1200 px.
- `overview.jpg` — the center (playable) half of `map/overview.dds`, 1600 px.
- `soil-classes.png` — `map/data/soilMap.png` with one color per PF class.

## Previewing locally (optional)

Needs Ruby. From this folder:

```
gem install bundler
bundle init && bundle add github-pages --group jekyll_plugins
bundle exec jekyll serve
```

Then open <http://localhost:4000/FS25_Manvel_4X/>. `_config.yml` keeps the
`Gemfile` this creates out of the published site; leave it uncommitted
unless you want to pin versions.
