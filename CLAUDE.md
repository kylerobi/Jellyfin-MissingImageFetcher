# Working on this repository

Jellyfin plugin (C#, `src/`) that fetches missing Primary images. It ships two builds: 12.0.0.N for Jellyfin 12 (.NET 10) and 10.11.0.N for Jellyfin 10.11 (.NET 9). `build.sh` builds both into `dist/` and updates `manifest.json`; Jellyfin downloads the zips from `dist/` on `main`. See README.md.

## Releases

- Releases happen after the PR is merged, from the latest `main`. Claude publishes them with the **Publish release** button, but only after asking the maintainer and getting a yes each time:
  `gh api -X POST repos/kylerobi/Jellyfin-MissingImageFetcher/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[release_version]=N' -f 'inputs[changelog]=What changed, in one line'`
  (or Actions → Publish release → Run workflow on `main`). N is the release number: 1 publishes 12.0.0.1 and 10.11.0.1.
- The workflow (`.github/workflows/release.yml`) runs `build.sh`, commits the zips and `manifest.json` to `main`, checks each download against its manifest checksum, then creates the `v12.0.0.N` tag and release with both zips. It refuses numbers that aren't higher than every 12.0.0.x / 10.11.0.x version in `manifest.json`.
- Don't commit release zips or edit `manifest.json` by hand except to remove a broken entry. A release's version can't be reused. If a release goes wrong, release the next number.

## Tabs and Menus notice

The settings page starts with a notice that asks for the Tabs and Menus plugin (`needsTabsAndMenus`). Every plugin of the catalog has the same block; its source is `docs/needs-tabs-and-menus.html` in jellyfin-plugin-tabs-and-menus. Change it there first, then copy it.
