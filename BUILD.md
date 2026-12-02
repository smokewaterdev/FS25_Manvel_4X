# Cutting a release

How to package and publish a new version of Manvel 4X. This is a checklist for
future-you, not exhaustive documentation — see `.gitattributes` and
`tools/build_release.py` themselves for the reasoning behind specific choices.

## 0. One release branch, one PR

All work for the next version goes on a single `release/<version>` branch
(e.g. `release/0.8.1.0`), one commit per fix, with a single PR into `main`.
Don't open a PR per fix — branches based on other branches turn into a
retargeting mess the moment one of them merges. Put `Fixes #N` in the PR
description so GitHub closes the issues on merge.

Every commit adds its own entry under `CHANGELOG.md`'s `[Unreleased]`
section as it's made, including a **Save compatibility** line.

## 1. Bump the version

On the release branch, edit `modDesc.xml`:

```xml
<version>0.8.1.0</version>
```

and move everything under `## [Unreleased]` in `CHANGELOG.md` to a new
`## [0.8.1.0] - YYYY-MM-DD` heading (leave the empty `[Unreleased]` heading
and its intro paragraph in place). Commit both together
(`git commit -am "Bump version to 0.8.1.0"`) so the bump is a clean,
findable commit, push, then merge the PR. Steps 2–3 run from `main` after
the merge.

## 2. Build the zip

```
python tools/build_release.py --version
```

Writes `releases/FS25_Manvel_4X.zip` and a version-tagged copy,
`releases/FS25_Manvel_4X_<version>.zip`, both read from `modDesc.xml`. The
`releases/` folder is gitignored — it's build output, never commit it.

**Upload `FS25_Manvel_4X.zip`, never the version-tagged copy.** FS25 takes a
mod's name from its zip filename, and only accepts names made of letters,
digits and underscores — the dots in `FS25_Manvel_4X_0.8.0.3.zip` make the
game skip it. The name is also what savegames record, so it has to stay
`FS25_Manvel_4X` from release to release. Players had to rename the download
before the map would work (reported in #1). The versioned copy is
only for keeping your own archive of past builds; it never goes to players.

What's excluded and why (edit `EXCLUDE_DIRS` / `EXCLUDE_FILES` /
`EXCLUDE_PATTERNS` at the top of the script if this needs to change):

- `.git/`, `tools/` — dev-only, not needed to play the map
- `docs/`, `.github/` — the project website (GitHub Pages builds it straight
  from `docs/` on `main`), not part of the mod
- `map/CSVdata3/` — traffic pipeline source, already baked into `map.i3d`
- `manvel.osm`, `manvel_parcels.osm`, `AutoDriveUsersData.xml` — dev/local state, not part of the mod

`AutoDrive_init_config.xml` **is** included: it's the AutoDrive network
that ships with the map, and AutoDrive loads it into every new save.
- the six `densityMap_*.png` files in `map/data/` — GE's own paint-source
  companions to the `.gdm` binaries it ships next to; referenced only in
  `map.i3d`'s `<Files>` table, never in `map.xml`, so the game never loads
  them at runtime. Needed for continued editing in GE, not for players.
- GE terrain caches, `*_backup.*`, OS/Python junk

`README.md` **is** included on purpose — it's the player-facing doc now,
not just a repo doc.

Sanity-check what would ship without writing anything:

```
python tools/build_release.py --list-only
```

## 3. Tag it and create a GitHub Release

Don't check the zip into git and don't tell people to clone the repo — that
just re-creates the history bloat the LFS migration fixed. Releases store
the zip as a binary asset completely separate from the git repo and from
the LFS quota.

The tag and the release are the same action — creating a release on GitHub
lets you pick or create the tag right there, so there's no separate `git tag`
step needed first.

**Web UI:** repo page → Releases → "Draft a new release" → type a new tag
matching the version (e.g. `v0.8.0.0`) → drag
`releases/FS25_Manvel_4X.zip` (the unversioned one) into the assets box →
write release notes → Publish. The version lives in the tag and the release
title, not in the filename.

**`gh` CLI**, if set up on Windows:

```
gh release create v<version> releases/FS25_Manvel_4X.zip \
  --title "v<version>" --notes "..."
```

## 4. Push

Do this from Windows, not from any sandboxed/remote shell — pushing needs
your GitHub SSH key, and the pre-push hook needs `git lfs install` to have
been run at least once so it uploads LFS objects automatically.

```
git lfs install
git push origin main
git push origin v<version>          # only if you created the tag manually
                                     # instead of through a Release
```

## Known limits to watch

- **Every GIANTS Editor save rewrites `map/map.i3d.shapes`** (same size,
  every byte different — it's re-encoded on each save even when no
  geometry changed) and touches the timestamps of all the terrain/density
  files. Only the `.shapes` file and anything you actually edited show up
  in `git status`; commit the `.shapes` resave through LFS from Windows.

- **`map/map.i3d` is deliberately left out of Git LFS** (stays diffable
  text — that's how node/UserAttribute regressions get caught) but GitHub
  warns above 50MB and hard-rejects above 100MB. It was 54.29MB as of
  2026-09-01. If it keeps growing, either start diffing it less carefully
  and LFS-track `*.i3d`, or split the scene.
- **GitHub LFS free tier is 10GB storage / 10GB bandwidth per month**
  (Free/Pro plans) — this repo's LFS content is currently under 1GB, so
  there's plenty of headroom, but a lot of large new binaries between
  releases is worth keeping an eye on.
- **A force-push rewrites history for anyone else with a clone.** The
  2026-09-01 LFS migration already did the one big rewrite this repo should
  need; normal releases going forward are plain (non-force) pushes.
